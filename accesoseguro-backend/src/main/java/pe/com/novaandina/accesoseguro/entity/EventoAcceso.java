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

@Entity
@Table(name = "evento_acceso")
public class EventoAcceso {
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
    }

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

    public static EventoAcceso ingreso(CodigoQr qr, Usuario portero, LocalDateTime ahoraUtc) {
        EventoAcceso e = new EventoAcceso();
        e.codigoQr = qr;
        e.portero = portero;
        e.validadoEn = qr.getValidadoEn();
        e.registradoEn = ahoraUtc;
        return e;
    }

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
