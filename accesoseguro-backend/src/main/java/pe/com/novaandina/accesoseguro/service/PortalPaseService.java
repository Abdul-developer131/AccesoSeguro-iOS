package pe.com.novaandina.accesoseguro.service;

import java.time.Clock;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.temporal.ChronoUnit;
import java.util.List;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import pe.com.novaandina.accesoseguro.config.TiempoConfig;
import pe.com.novaandina.accesoseguro.dto.PaseExternoForm;
import pe.com.novaandina.accesoseguro.dto.PaseFila;
import pe.com.novaandina.accesoseguro.entity.CodigoQr;
import pe.com.novaandina.accesoseguro.entity.EstadoPase;
import pe.com.novaandina.accesoseguro.entity.EstadoQr;
import pe.com.novaandina.accesoseguro.entity.PaseVisitante;
import pe.com.novaandina.accesoseguro.entity.TipoDocumento;
import pe.com.novaandina.accesoseguro.entity.Usuario;
import pe.com.novaandina.accesoseguro.exception.Conflicto;
import pe.com.novaandina.accesoseguro.exception.ConflictoException;
import pe.com.novaandina.accesoseguro.exception.DatoInvalido;
import pe.com.novaandina.accesoseguro.exception.SolicitudInvalidaException;
import pe.com.novaandina.accesoseguro.repository.CodigoQrRepository;
import pe.com.novaandina.accesoseguro.repository.EstadoPaseRepository;
import pe.com.novaandina.accesoseguro.repository.EstadoQrRepository;
import pe.com.novaandina.accesoseguro.repository.PaseVisitanteRepository;
import pe.com.novaandina.accesoseguro.repository.TipoDocumentoRepository;
import pe.com.novaandina.accesoseguro.repository.UsuarioRepository;

/** Pases de visitante desde el portal del administrador (secciones 6.5 y 7.3). */
@Service
public class PortalPaseService {

    private final PaseVisitanteRepository pases;
    private final EstadoPaseRepository estadosPase;
    private final EstadoQrRepository estadosQr;
    private final CodigoQrRepository codigos;
    private final TipoDocumentoRepository tiposDocumento;
    private final UsuarioRepository usuarios;
    private final Clock reloj;

    public PortalPaseService(PaseVisitanteRepository pases, EstadoPaseRepository estadosPase,
            EstadoQrRepository estadosQr, CodigoQrRepository codigos, TipoDocumentoRepository tiposDocumento,
            UsuarioRepository usuarios, Clock reloj) {
        this.pases = pases;
        this.estadosPase = estadosPase;
        this.estadosQr = estadosQr;
        this.codigos = codigos;
        this.tiposDocumento = tiposDocumento;
        this.usuarios = usuarios;
        this.reloj = reloj;
    }

    /** Todos los pases: primero los pendientes. */
    @Transactional(readOnly = true)
    public List<PaseFila> listar() {
        return pases.paraPortal().stream().map(PaseFila::desde).toList();
    }

    @Transactional(readOnly = true)
    public PaseFila fila(Integer id) {
        return PaseFila.desde(buscar(id));
    }

    /** true si el QR del pase ya se usó en la puerta. */
    @Transactional(readOnly = true)
    public boolean qrUsado(Integer paseId) {
        return codigos.dePase(paseId).map(q -> !q.estaEmitido()).orElse(false);
    }

    /** Aprueba una invitación pendiente y crea su QR, que vale hasta el fin del día de la visita. */
    @Transactional
    public PaseFila aprobar(Integer adminId, Integer paseId) {
        PaseVisitante pase = pendienteBloqueado(paseId);
        if (pase.getFechaVisita().isBefore(hoyEnLima())) {
            throw new ConflictoException(Conflicto.PASE_FECHA_PASADA);
        }
        LocalDateTime ahora = ahora();
        pase.aprobar(usuarios.getReferenceById(adminId), estadosPase.getReferenceById(EstadoPase.APROBADO), ahora);
        emitirQr(pase, ahora);
        return PaseFila.desde(pase);
    }

    /** Rechaza una invitación pendiente; el motivo lo ve el invitante en la app. */
    @Transactional
    public PaseFila rechazar(Integer adminId, Integer paseId, String motivo) {
        String texto = motivo == null ? "" : ReglasPase.limpiar(motivo);
        if (texto.isEmpty() || texto.length() > 255) {
            throw new SolicitudInvalidaException(DatoInvalido.MOTIVO_RECHAZO_VACIO);
        }
        PaseVisitante pase = pendienteBloqueado(paseId);
        pase.rechazar(usuarios.getReferenceById(adminId), estadosPase.getReferenceById(EstadoPase.RECHAZADO), texto,
                ahora());
        return PaseFila.desde(pase);
    }

    /** Pase de un visitante externo: nace aprobado y con su QR. Devuelve el id. */
    @Transactional
    public Integer crearExterno(Integer adminId, PaseExternoForm f) {
        TipoDocumento tipo = tiposDocumento.findById(f.getTipoDocumentoId())
                .orElseThrow(() -> new SolicitudInvalidaException(DatoInvalido.TIPO_DOCUMENTO_INVALIDO));
        String documento = ReglasPase.documento(tipo, f.getNumeroDocumento());
        ReglasPase.validarFecha(f.getFechaVisita(), hoyEnLima());

        Usuario admin = usuarios.getReferenceById(adminId);
        LocalDateTime ahora = ahora();
        PaseVisitante pase = PaseVisitante.crearExterno(admin, ReglasPase.limpiar(f.getNombres()),
                ReglasPase.limpiar(f.getApellidos()), tipo, documento, ReglasPase.limpiar(f.getEmpresa()),
                ReglasPase.limpiar(f.getMotivo()), f.getFechaVisita(),
                estadosPase.getReferenceById(EstadoPase.APROBADO), ahora);
        pases.save(pase);
        emitirQr(pase, ahora);
        return pase.getId();
    }

    /** Imagen PNG del QR de un pase aprobado. */
    @Transactional(readOnly = true)
    public byte[] qrPng(Integer paseId) {
        CodigoQr qr = codigos.dePase(paseId).orElseThrow(() -> new ConflictoException(Conflicto.PASE_INEXISTENTE));
        return QrImagen.png(qr.getToken());
    }

    private void emitirQr(PaseVisitante pase, LocalDateTime ahora) {
        codigos.save(CodigoQr.emitirParaPase(pase, estadosQr.getReferenceById(EstadoQr.EMITIDO), ahora,
                ReglasPase.finDelDia(pase.getFechaVisita())));
    }

    /** Bloquea la fila: si dos administradores revisan el mismo pase a la vez, el segundo ve el estado ya cambiado. */
    private PaseVisitante pendienteBloqueado(Integer id) {
        PaseVisitante pase = pases.buscarParaActualizar(id)
                .orElseThrow(() -> new ConflictoException(Conflicto.PASE_INEXISTENTE));
        if (!pase.estaPendiente()) {
            throw new ConflictoException(Conflicto.PASE_YA_REVISADO);
        }
        return pase;
    }

    private PaseVisitante buscar(Integer id) {
        return pases.findById(id).orElseThrow(() -> new ConflictoException(Conflicto.PASE_INEXISTENTE));
    }

    private LocalDate hoyEnLima() {
        return LocalDate.now(reloj.withZone(TiempoConfig.ZONA_LIMA));
    }

    private LocalDateTime ahora() {
        return LocalDateTime.now(reloj).truncatedTo(ChronoUnit.MILLIS);
    }
}
