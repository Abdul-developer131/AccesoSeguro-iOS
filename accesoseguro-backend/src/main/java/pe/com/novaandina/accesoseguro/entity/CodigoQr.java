package pe.com.novaandina.accesoseguro.entity;

import java.time.LocalDateTime;
import java.time.temporal.ChronoUnit;
import java.util.UUID;

import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;

@Entity
@Table(name = "codigo_qr")
public class CodigoQr {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, unique = true, length = 36)
    @JdbcTypeCode(SqlTypes.CHAR)
    private String token;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "usuario_id")
    private Usuario usuario;

    @OneToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "pase_visitante_id", unique = true)
    private PaseVisitante pase;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "estado_qr_id", nullable = false)
    private EstadoQr estado;

    @Column(name = "generado_en", nullable = false)
    private LocalDateTime generadoEn;

    @Column(name = "vence_en", nullable = false)
    private LocalDateTime venceEn;

    @Column(name = "validado_en")
    private LocalDateTime validadoEn;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "validado_por")
    private Usuario validadoPor;

    protected CodigoQr() {
    }

    public static CodigoQr emitir(Usuario dueno, EstadoQr emitido, LocalDateTime ahoraUtc, long vigenciaSegundos) {
        CodigoQr qr = new CodigoQr();
        qr.token = UUID.randomUUID().toString();
        qr.usuario = dueno;
        qr.estado = emitido;
        qr.generadoEn = ahoraUtc.truncatedTo(ChronoUnit.MILLIS);
        qr.venceEn = qr.generadoEn.plusSeconds(vigenciaSegundos);
        return qr;
    }

    public static CodigoQr emitirParaPase(PaseVisitante pase, EstadoQr emitido, LocalDateTime ahoraUtc,
            LocalDateTime venceEnUtc) {
        CodigoQr qr = new CodigoQr();
        qr.token = UUID.randomUUID().toString();
        qr.pase = pase;
        qr.estado = emitido;
        qr.generadoEn = ahoraUtc.truncatedTo(ChronoUnit.MILLIS);
        qr.venceEn = venceEnUtc;
        return qr;
    }

    public boolean esDeVisitante() {
        return pase != null;
    }

    public boolean estaEmitido() {
        return estado.getId() == EstadoQr.EMITIDO;
    }

    public boolean estaValidado() {
        return estado.getId() == EstadoQr.VALIDADO;
    }

    public boolean estaConsumido() {
        return estado.getId() == EstadoQr.CONSUMIDO;
    }

    public boolean estaVencido(LocalDateTime ahoraUtc) {
        return !ahoraUtc.isBefore(venceEn);
    }

    public boolean fueValidadoPor(Usuario portero) {
        return validadoPor != null && validadoPor.getId().equals(portero.getId());
    }

    public LocalDateTime confirmarAntesDe(long ventanaSegundos) {
        return validadoEn.plusSeconds(ventanaSegundos);
    }

    public void validar(Usuario portero, EstadoQr validado, LocalDateTime ahoraUtc) {
        if (!estaEmitido()) {
            throw new IllegalStateException("Solo un QR EMITIDO se puede validar");
        }
        this.estado = validado;
        this.validadoEn = ahoraUtc;
        this.validadoPor = portero;
    }

    public void liberarValidacion(EstadoQr emitido) {
        if (!estaValidado()) {
            throw new IllegalStateException("Solo un QR VALIDADO se puede liberar");
        }
        this.estado = emitido;
        this.validadoEn = null;
        this.validadoPor = null;
    }

    public void consumir(EstadoQr consumido) {
        if (!estaValidado()) {
            throw new IllegalStateException("Solo un QR VALIDADO se puede consumir");
        }
        this.estado = consumido;
    }

    public Long getId() {
        return id;
    }

    public String getToken() {
        return token;
    }

    public Usuario getUsuario() {
        return usuario;
    }

    public PaseVisitante getPase() {
        return pase;
    }

    public EstadoQr getEstado() {
        return estado;
    }

    public LocalDateTime getGeneradoEn() {
        return generadoEn;
    }

    public LocalDateTime getVenceEn() {
        return venceEn;
    }

    public LocalDateTime getValidadoEn() {
        return validadoEn;
    }

    public Usuario getValidadoPor() {
        return validadoPor;
    }
}
