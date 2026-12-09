package pe.com.novaandina.accesoseguro.service;

import java.time.Clock;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Map;
import java.util.function.Function;
import java.util.regex.Pattern;
import java.util.stream.Collectors;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import pe.com.novaandina.accesoseguro.config.TiempoConfig;
import pe.com.novaandina.accesoseguro.dto.PaseRespuesta;
import pe.com.novaandina.accesoseguro.dto.PaseSolicitud;
import pe.com.novaandina.accesoseguro.entity.CodigoQr;
import pe.com.novaandina.accesoseguro.entity.EstadoPase;
import pe.com.novaandina.accesoseguro.entity.PaseVisitante;
import pe.com.novaandina.accesoseguro.entity.TipoDocumento;
import pe.com.novaandina.accesoseguro.entity.Usuario;
import pe.com.novaandina.accesoseguro.exception.AccesoDenegadoException;
import pe.com.novaandina.accesoseguro.exception.Conflicto;
import pe.com.novaandina.accesoseguro.exception.ConflictoException;
import pe.com.novaandina.accesoseguro.exception.DatoInvalido;
import pe.com.novaandina.accesoseguro.exception.MotivoRechazo;
import pe.com.novaandina.accesoseguro.exception.SolicitudInvalidaException;
import pe.com.novaandina.accesoseguro.repository.CodigoQrRepository;
import pe.com.novaandina.accesoseguro.repository.EstadoPaseRepository;
import pe.com.novaandina.accesoseguro.repository.PaseVisitanteRepository;
import pe.com.novaandina.accesoseguro.repository.TipoDocumentoRepository;
import pe.com.novaandina.accesoseguro.repository.UsuarioRepository;

/** Pases de visitante que solicita un miembro (sección 6.5). La revisión la hace el portal. */
@Service
public class PaseService {

    /** Máximo de pases pendientes o aprobados por invitante y día de visita (regla 6.5.4). */
    static final int MAXIMO_POR_DIA = 3;
    /** Hasta cuántos días adelante se puede invitar. */
    static final int DIAS_DE_ANTICIPACION = 30;

    private static final short DNI = 1;
    private static final Pattern FORMATO_DNI = Pattern.compile("\\d{8}");
    /** Carné de extranjería o pasaporte. */
    private static final Pattern FORMATO_OTRO = Pattern.compile("[A-Z0-9]{6,12}");

    private final CuentaService cuentas;
    private final UsuarioRepository usuarios;
    private final PaseVisitanteRepository pases;
    private final EstadoPaseRepository estados;
    private final TipoDocumentoRepository tiposDocumento;
    private final CodigoQrRepository codigos;
    private final Clock reloj;

    public PaseService(CuentaService cuentas, UsuarioRepository usuarios, PaseVisitanteRepository pases,
            EstadoPaseRepository estados, TipoDocumentoRepository tiposDocumento, CodigoQrRepository codigos,
            Clock reloj) {
        this.cuentas = cuentas;
        this.usuarios = usuarios;
        this.pases = pases;
        this.estados = estados;
        this.tiposDocumento = tiposDocumento;
        this.codigos = codigos;
        this.reloj = reloj;
    }

    /** Un miembro invita a un visitante; el pase queda PENDIENTE. */
    @Transactional
    public PaseRespuesta solicitar(String uid, PaseSolicitud s) {
        Usuario invitante = miembroHabilitado(uid);

        TipoDocumento tipo = tiposDocumento.findById(s.tipoDocumentoId())
                .orElseThrow(() -> new SolicitudInvalidaException(DatoInvalido.TIPO_DOCUMENTO_INVALIDO));
        String documento = s.numeroDocumento().strip().toUpperCase();
        Pattern formato = tipo.getId() == DNI ? FORMATO_DNI : FORMATO_OTRO;
        if (!formato.matcher(documento).matches()) {
            throw new SolicitudInvalidaException(DatoInvalido.DOCUMENTO_INVALIDO);
        }

        LocalDate hoyEnLima = LocalDate.now(reloj.withZone(TiempoConfig.ZONA_LIMA));
        LocalDate fecha = s.fechaVisita();
        if (fecha.isBefore(hoyEnLima) || fecha.isAfter(hoyEnLima.plusDays(DIAS_DE_ANTICIPACION))) {
            throw new SolicitudInvalidaException(DatoInvalido.FECHA_VISITA_INVALIDA);
        }

        // Bloquear al invitante: si envía dos solicitudes a la vez, la segunda espera
        // aquí y cuenta también el pase de la primera.
        usuarios.bloquear(invitante.getId());
        if (pases.vigentesDelDia(invitante, fecha) >= MAXIMO_POR_DIA) {
            throw new ConflictoException(Conflicto.LIMITE_PASES);
        }

        LocalDateTime ahora = LocalDateTime.now(reloj).truncatedTo(ChronoUnit.MILLIS);
        PaseVisitante pase = PaseVisitante.solicitar(invitante, limpiar(s.nombres()), limpiar(s.apellidos()), tipo,
                documento, limpiar(s.motivo()), fecha, estados.getReferenceById(EstadoPase.PENDIENTE), ahora);
        pases.save(pase);
        return PaseRespuesta.desde(pase, null);
    }

    /** "Mis invitaciones": los pases del miembro, con el QR de los aprobados. */
    @Transactional(readOnly = true)
    public List<PaseRespuesta> listar(String uid) {
        Usuario invitante = miembroHabilitado(uid);
        List<PaseVisitante> lista = pases.deInvitante(invitante);
        Map<Integer, CodigoQr> qrPorPase = lista.isEmpty() ? Map.of()
                : codigos.deLosPases(lista).stream()
                        .collect(Collectors.toMap(q -> q.getPase().getId(), Function.identity()));
        return lista.stream().map(p -> PaseRespuesta.desde(p, qrPorPase.get(p.getId()))).toList();
    }

    /** El invitante anula un pase mientras está pendiente (regla 6.5.5). */
    @Transactional
    public PaseRespuesta anular(String uid, Integer id) {
        Usuario invitante = miembroHabilitado(uid);
        // Un pase ajeno responde igual que uno inexistente: no revela que existe.
        PaseVisitante pase = pases.buscarParaActualizar(id)
                .filter(p -> p.fueRegistradoPor(invitante))
                .orElseThrow(() -> new ConflictoException(Conflicto.PASE_NO_ENCONTRADO));
        if (!pase.estaPendiente()) {
            throw new ConflictoException(Conflicto.PASE_NO_ANULABLE);
        }
        pase.anular(estados.getReferenceById(EstadoPase.ANULADO));
        return PaseRespuesta.desde(pase, null);
    }

    private Usuario miembroHabilitado(String uid) {
        Usuario usuario = cuentas.cuentaHabilitada(uid);
        if (!usuario.esMiembro()) {
            throw new AccesoDenegadoException(MotivoRechazo.ROL_NO_PERMITIDO);
        }
        return usuario;
    }

    /** Quita espacios al inicio y al final, y deja uno solo entre palabras. */
    private static String limpiar(String texto) {
        return texto.strip().replaceAll("\\s+", " ");
    }
}
