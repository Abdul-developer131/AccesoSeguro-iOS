package pe.com.novaandina.accesoseguro.service;

import java.time.Clock;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Optional;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import pe.com.novaandina.accesoseguro.config.TiempoConfig;
import pe.com.novaandina.accesoseguro.dto.DecisionRespuesta;
import pe.com.novaandina.accesoseguro.dto.LecturaTurnoRespuesta;
import pe.com.novaandina.accesoseguro.dto.ValidacionRespuesta;
import pe.com.novaandina.accesoseguro.entity.CodigoQr;
import pe.com.novaandina.accesoseguro.entity.EstadoQr;
import pe.com.novaandina.accesoseguro.entity.EventoAcceso;
import pe.com.novaandina.accesoseguro.entity.PaseVisitante;
import pe.com.novaandina.accesoseguro.entity.Usuario;
import pe.com.novaandina.accesoseguro.exception.AccesoDenegadoException;
import pe.com.novaandina.accesoseguro.exception.Conflicto;
import pe.com.novaandina.accesoseguro.exception.ConflictoException;
import pe.com.novaandina.accesoseguro.exception.MotivoRechazo;
import pe.com.novaandina.accesoseguro.model.Denegacion;
import pe.com.novaandina.accesoseguro.repository.CodigoQrRepository;
import pe.com.novaandina.accesoseguro.repository.EstadoQrRepository;
import pe.com.novaandina.accesoseguro.repository.EventoAccesoRepository;
import pe.com.novaandina.accesoseguro.repository.MotivoDenegacionRepository;

/** Validación, confirmación y rechazo en la puerta (regla 6.3). */
@Service
public class AccesoService {

    private final CuentaService cuentas;
    private final CodigoQrRepository codigos;
    private final EstadoQrRepository estados;
    private final EventoAccesoRepository eventos;
    private final MotivoDenegacionRepository motivos;
    private final FotoService fotos;
    private final Clock reloj;
    private final long ventanaSegundos;
    private final long horasAlerta;

    public AccesoService(CuentaService cuentas, CodigoQrRepository codigos, EstadoQrRepository estados,
            EventoAccesoRepository eventos, MotivoDenegacionRepository motivos, FotoService fotos, Clock reloj,
            @Value("${accesoseguro.acceso.ventana-confirmacion-segundos}") long ventanaSegundos,
            @Value("${accesoseguro.acceso.alerta-suplantacion-horas}") long horasAlerta) {
        if (ventanaSegundos <= 0) {
            throw new IllegalArgumentException(
                    "accesoseguro.acceso.ventana-confirmacion-segundos debe ser mayor que 0");
        }
        if (horasAlerta <= 0) {
            throw new IllegalArgumentException("accesoseguro.acceso.alerta-suplantacion-horas debe ser mayor que 0");
        }
        this.cuentas = cuentas;
        this.codigos = codigos;
        this.estados = estados;
        this.eventos = eventos;
        this.motivos = motivos;
        this.fotos = fotos;
        this.reloj = reloj;
        this.ventanaSegundos = ventanaSegundos;
        this.horasAlerta = horasAlerta;
    }

    /**
     * Valida el QR sin consumirlo (regla 6.3.2). Si falla una verificación registra
     * la denegación y responde DENEGADO; si pasa, el QR queda VALIDADO por este portero.
     */
    @Transactional
    public ValidacionRespuesta validar(String uidPortero, String tokenLeido) {
        Usuario portero = porteroHabilitado(uidPortero);
        LocalDateTime ahora = LocalDateTime.now(reloj).truncatedTo(ChronoUnit.MILLIS);

        Optional<CodigoQr> encontrado = codigos.buscarParaActualizar(tokenLeido);
        if (encontrado.isEmpty()) {
            eventos.save(EventoAcceso.tokenDesconocido(tokenLeido, portero,
                    motivos.getReferenceById(Denegacion.QR_INVALIDO.getId()), ahora));
            return ValidacionRespuesta.denegado(Denegacion.QR_INVALIDO);
        }
        CodigoQr qr = encontrado.get();

        // El mismo portero vuelve a leer un QR que ya validó (p. ej. se perdió la
        // respuesta por la red): se le reenvían los datos mientras dure la ventana (regla 6.3.8).
        if (qr.estaValidado() && qr.fueValidadoPor(portero)) {
            if (ahora.isAfter(qr.confirmarAntesDe(ventanaSegundos))) {
                return denegar(qr, portero, Denegacion.QR_VENCIDO, ahora);
            }
            return respuestaValidado(qr);
        }

        if (!qr.estaEmitido()) {
            return denegar(qr, portero, Denegacion.QR_USADO, ahora);
        }
        if (qr.estaVencido(ahora)) {
            return denegar(qr, portero, Denegacion.QR_VENCIDO, ahora);
        }
        LocalDate hoyEnLima = LocalDate.now(reloj.withZone(TiempoConfig.ZONA_LIMA));
        if (qr.esDeVisitante()) {
            // Pase de visitante (regla 6.5): después del día de la visita ya cayó en QR_VENCIDO.
            PaseVisitante pase = qr.getPase();
            if (hoyEnLima.isBefore(pase.getFechaVisita())) {
                return denegar(qr, portero, Denegacion.PASE_FUERA_DE_FECHA, ahora);
            }
            // El pase deja de valer si quien lo registró ya no está habilitado (regla 6.5.6).
            Usuario responsable = pase.getRegistradoPor();
            if (!responsable.estaActivo() || !responsable.estaVigente(hoyEnLima)) {
                return denegar(qr, portero, Denegacion.RESPONSABLE_NO_HABILITADO, ahora);
            }
        } else {
            Usuario titular = qr.getUsuario();
            if (!titular.estaActivo()) {
                return denegar(qr, portero, Denegacion.CUENTA_INACTIVA, ahora);
            }
            if (!titular.estaVigente(hoyEnLima)) {
                return denegar(qr, portero, Denegacion.VIGENCIA_VENCIDA, ahora);
            }
        }

        qr.validar(portero, estados.getReferenceById(EstadoQr.VALIDADO), ahora);
        // Si la foto no se puede leer, FotoNoDisponibleException deshace la transacción
        // y el QR sigue EMITIDO: o llega todo o no llega nada.
        return respuestaValidado(qr);
    }

    /** El portero confirma que la persona coincide con la foto: registra el ingreso. */
    @Transactional
    public DecisionRespuesta confirmar(String uidPortero, String token) {
        return decidir(uidPortero, token, true, null);
    }

    /** El portero rechaza por suplantación: registra la denegación con la observación. */
    @Transactional
    public DecisionRespuesta rechazar(String uidPortero, String token, String observacion) {
        String nota = observacion == null || observacion.isBlank() ? null : observacion.strip();
        return decidir(uidPortero, token, false, nota);
    }

    /**
     * Confirmar o rechazar (reglas 6.3.3 a 6.3.7). Ambos consumen el QR.
     * Un reintento de la misma decisión devuelve el evento existente sin duplicarlo.
     */
    private DecisionRespuesta decidir(String uidPortero, String token, boolean esIngreso, String observacion) {
        Usuario portero = porteroHabilitado(uidPortero);
        LocalDateTime ahora = LocalDateTime.now(reloj).truncatedTo(ChronoUnit.MILLIS);

        CodigoQr qr = codigos.buscarParaActualizar(token)
                .orElseThrow(() -> new ConflictoException(Conflicto.QR_NO_ENCONTRADO));
        if (qr.estaEmitido()) {
            throw new ConflictoException(Conflicto.QR_NO_VALIDADO);
        }
        if (!qr.fueValidadoPor(portero)) {
            throw new ConflictoException(Conflicto.VALIDADO_POR_OTRO_PORTERO);
        }

        // Reintento: se revisa antes que la ventana para que un reintento tardío
        // reciba la decisión ya registrada y no un error.
        if (qr.estaConsumido()) {
            EventoAcceso previo = eventos.decision(qr)
                    .orElseThrow(() -> new IllegalStateException("QR consumido sin decisión: " + qr.getId()));
            if (previo.esIngreso() != esIngreso) {
                throw new ConflictoException(Conflicto.DECISION_DISTINTA);
            }
            return DecisionRespuesta.desde(previo, true);
        }

        if (ahora.isAfter(qr.confirmarAntesDe(ventanaSegundos))) {
            throw new ConflictoException(Conflicto.VENTANA_VENCIDA);
        }

        qr.consumir(estados.getReferenceById(EstadoQr.CONSUMIDO));
        EventoAcceso evento = esIngreso
                ? EventoAcceso.ingreso(qr, portero, ahora)
                : EventoAcceso.suplantacion(qr, portero,
                        motivos.getReferenceById(Denegacion.SUPLANTACION.getId()), observacion, ahora);
        eventos.save(evento);
        return DecisionRespuesta.desde(evento, false);
    }

    /**
     * "Mi turno" (sección 8.1): todas las lecturas que registró el portero hoy, en hora de
     * Lima (ingresos, rechazos y denegaciones automáticas). El instituto cierra antes de la
     * medianoche, así que el día coincide con el turno. Las de otros porteros no se incluyen.
     */
    @Transactional(readOnly = true)
    public List<LecturaTurnoRespuesta> turno(String uidPortero) {
        Usuario portero = porteroHabilitado(uidPortero);
        LocalDate hoyEnLima = LocalDate.now(reloj.withZone(TiempoConfig.ZONA_LIMA));
        LocalDateTime desde = hoyEnLima.atStartOfDay(TiempoConfig.ZONA_LIMA)
                .withZoneSameInstant(ZoneOffset.UTC).toLocalDateTime();
        return eventos.delPortero(portero, desde, desde.plusDays(1)).stream()
                .map(LecturaTurnoRespuesta::desde).toList();
    }

    private Usuario porteroHabilitado(String uid) {
        Usuario usuario = cuentas.cuentaHabilitada(uid);
        if (!usuario.esPortero()) {
            throw new AccesoDenegadoException(MotivoRechazo.ROL_NO_PERMITIDO);
        }
        return usuario;
    }

    private ValidacionRespuesta denegar(CodigoQr qr, Usuario portero, Denegacion motivo, LocalDateTime ahora) {
        eventos.save(EventoAcceso.denegacionAutomatica(qr, portero, motivos.getReferenceById(motivo.getId()), ahora));
        return ValidacionRespuesta.denegado(motivo);
    }

    private ValidacionRespuesta respuestaValidado(CodigoQr qr) {
        var confirmarAntesDe = qr.confirmarAntesDe(ventanaSegundos).toInstant(ZoneOffset.UTC);
        if (qr.esDeVisitante()) {
            PaseVisitante pase = qr.getPase();
            var visitante = new ValidacionRespuesta.Visitante(pase.getNombres(), pase.getApellidos(),
                    pase.getTipoDocumento().getNombre(), pase.getNumeroDocumento(), pase.getEmpresa(),
                    pase.getMotivo(), datosDe(pase.getRegistradoPor()));
            return ValidacionRespuesta.visitanteValidado(visitante, confirmarAntesDe);
        }
        Usuario titular = qr.getUsuario();
        String foto = fotos.miniaturaEnBase64(titular.getFotoRuta());
        var ultimoIngreso = eventos.ultimoIngreso(titular).map(t -> t.toInstant(ZoneOffset.UTC)).orElse(null);
        // Alerta, no bloquea: un rechazo puede ser un error del portero (sección 5).
        LocalDateTime desde = LocalDateTime.now(reloj).minusHours(horasAlerta);
        var ultimaSuplantacion = eventos.ultimaSuplantacion(titular, desde)
                .map(t -> t.toInstant(ZoneOffset.UTC)).orElse(null);
        return ValidacionRespuesta.validado(datosDe(titular), foto, ultimoIngreso, ultimaSuplantacion,
                confirmarAntesDe);
    }

    private static ValidacionRespuesta.Titular datosDe(Usuario u) {
        return new ValidacionRespuesta.Titular(u.getNombres(), u.getApellidos(), u.getRol().getNombre(),
                u.getCodigoInstitucional());
    }
}
