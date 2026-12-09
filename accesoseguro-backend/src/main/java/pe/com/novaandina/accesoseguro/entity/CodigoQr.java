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

/**
 * QR de un solo uso emitido por el servidor (sección 9.2, regla 6.2).
 * Es el carnet de un miembro (vence en segundos) o el QR de un pase de visitante
 * (vence al final del día de la visita); nunca ambos (CHECK chk_codigo_qr_dueno_o_pase).
 * Solo guarda un token opaco; los tiempos van en UTC (sección 9.5).
 */
@Entity
@Table(name = "codigo_qr")
public class CodigoQr {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    // CHAR(36) en MySQL: se indica el tipo JDBC para que ddl-auto=validate
    // no lo compare con VARCHAR.
    @Column(nullable = false, unique = true, length = 36)
    @JdbcTypeCode(SqlTypes.CHAR)
    private String token;

    /** Dueño, si es el carnet de un miembro; nulo si es de un pase. */
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "usuario_id")
    private Usuario usuario;

    /** Pase, si es de un visitante; nulo si es el carnet de un miembro. */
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
        // requerido por JPA
    }

    /**
     * Crea un QR nuevo en estado EMITIDO.
     *
     * @param emitido referencia al estado EMITIDO (no requiere consulta)
     * @param ahoraUtc hora del servidor en UTC
     */
    public static CodigoQr emitir(Usuario dueno, EstadoQr emitido, LocalDateTime ahoraUtc, long vigenciaSegundos) {
        CodigoQr qr = new CodigoQr();
        // UUID versión 4: 122 bits aleatorios de SecureRandom; no se puede adivinar ni deducir del usuario.
        qr.token = UUID.randomUUID().toString();
        qr.usuario = dueno;
        qr.estado = emitido;
        // DATETIME(3) guarda milisegundos y MySQL redondea el resto; se trunca aquí
        // para que la respuesta coincida exactamente con lo guardado.
        qr.generadoEn = ahoraUtc.truncatedTo(ChronoUnit.MILLIS);
        qr.venceEn = qr.generadoEn.plusSeconds(vigenciaSegundos);
        return qr;
    }

    /**
     * QR de un pase aprobado: vale hasta el fin del día de la visita (regla 6.5.2).
     *
     * @param venceEnUtc fin del día de la visita en Lima, expresado en UTC
     */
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

    /** Vencido desde el instante {@code venceEn} inclusive. */
    public boolean estaVencido(LocalDateTime ahoraUtc) {
        return !ahoraUtc.isBefore(venceEn);
    }

    /** Compara por id: no carga el proxy del portero. */
    public boolean fueValidadoPor(Usuario portero) {
        return validadoPor != null && validadoPor.getId().equals(portero.getId());
    }

    /** Hora límite para confirmar o rechazar después de validar (regla 6.3.6). */
    public LocalDateTime confirmarAntesDe(long ventanaSegundos) {
        return validadoEn.plusSeconds(ventanaSegundos);
    }

    /** EMITIDO -> VALIDADO. Hora y portero van juntos (CHECK chk_codigo_qr_validacion_completa). */
    public void validar(Usuario portero, EstadoQr validado, LocalDateTime ahoraUtc) {
        if (!estaEmitido()) {
            throw new IllegalStateException("Solo un QR EMITIDO se puede validar");
        }
        this.estado = validado;
        this.validadoEn = ahoraUtc;
        this.validadoPor = portero;
    }

    /** VALIDADO -> CONSUMIDO, al confirmar o rechazar (regla 6.3.3). */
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
