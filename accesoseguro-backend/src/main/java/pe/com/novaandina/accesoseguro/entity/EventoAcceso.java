package pe.com.novaandina.accesoseguro.entity;

import java.time.LocalDateTime;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.Table;

/**
 * Ingreso o acceso denegado (sección 9.2). Solo se inserta, nunca se modifica.
 * Sin motivo = ingreso. Tiempos en UTC (sección 9.5).
 */
@Entity
@Table(name = "evento_acceso")
public class EventoAcceso {

    /** Tamaño de la columna token_leido. */
    private static final int MAX_TOKEN_LEIDO = 255;

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "codigo_qr_id")
    private CodigoQr codigoQr;

    @Column(name = "token_leido", length = MAX_TOKEN_LEIDO)
    private String tokenLeido;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "portero_id", nullable = false)
    private Usuario portero;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "motivo_denegacion_id")
    private MotivoDenegacion motivo;

    @Column(length = 255)
    private String observacion;

    @Column(name = "validado_en", nullable = false)
    private LocalDateTime validadoEn;

    @Column(name = "registrado_en", nullable = false)
    private LocalDateTime registradoEn;

    protected EventoAcceso() {
        // requerido por JPA
    }

    /** Denegación automática al validar con un token que no existe (QR_INVALIDO). */
    public static EventoAcceso tokenDesconocido(String tokenLeido, Usuario portero, MotivoDenegacion qrInvalido,
            LocalDateTime ahoraUtc) {
        EventoAcceso e = new EventoAcceso();
        e.tokenLeido = tokenLeido.length() > MAX_TOKEN_LEIDO ? tokenLeido.substring(0, MAX_TOKEN_LEIDO) : tokenLeido;
        e.portero = portero;
        e.motivo = qrInvalido;
        e.validadoEn = ahoraUtc;
        e.registradoEn = ahoraUtc;
        return e;
    }

    /** Denegación automática al validar un QR existente (vencido, usado, cuenta inactiva o no vigente). */
    public static EventoAcceso denegacionAutomatica(CodigoQr qr, Usuario portero, MotivoDenegacion motivo,
            LocalDateTime ahoraUtc) {
        EventoAcceso e = new EventoAcceso();
        e.codigoQr = qr;
        e.portero = portero;
        e.motivo = motivo;
        e.validadoEn = ahoraUtc;
        e.registradoEn = ahoraUtc;
        return e;
    }

    /** Ingreso confirmado por el portero que validó (sin motivo). */
    public static EventoAcceso ingreso(CodigoQr qr, Usuario portero, LocalDateTime ahoraUtc) {
        EventoAcceso e = new EventoAcceso();
        e.codigoQr = qr;
        e.portero = portero;
        e.validadoEn = qr.getValidadoEn();
        e.registradoEn = ahoraUtc;
        return e;
    }

    /** Rechazo por suplantación, con observación opcional (regla 6.3.3). */
    public static EventoAcceso suplantacion(CodigoQr qr, Usuario portero, MotivoDenegacion suplantacion,
            String observacion, LocalDateTime ahoraUtc) {
        EventoAcceso e = new EventoAcceso();
        e.codigoQr = qr;
        e.portero = portero;
        e.motivo = suplantacion;
        e.observacion = observacion;
        e.validadoEn = qr.getValidadoEn();
        e.registradoEn = ahoraUtc;
        return e;
    }

    public boolean esIngreso() {
        return motivo == null;
    }

    public Long getId() {
        return id;
    }

    public CodigoQr getCodigoQr() {
        return codigoQr;
    }

    public String getTokenLeido() {
        return tokenLeido;
    }

    public Usuario getPortero() {
        return portero;
    }

    public MotivoDenegacion getMotivo() {
        return motivo;
    }

    public String getObservacion() {
        return observacion;
    }

    public LocalDateTime getValidadoEn() {
        return validadoEn;
    }

    public LocalDateTime getRegistradoEn() {
        return registradoEn;
    }
}
