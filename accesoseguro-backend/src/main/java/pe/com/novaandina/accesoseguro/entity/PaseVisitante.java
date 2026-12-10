package pe.com.novaandina.accesoseguro.entity;

import java.time.LocalDate;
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
 * Pase de visitante (sección 6.5): autoriza el ingreso de una persona sin cuenta
 * el día de la visita. Es nominal: el portero compara nombre y documento con el DNI.
 *
 * <p>Lo solicita un miembro (invitado, nace PENDIENTE) o lo crea el administrador
 * (externo, nace APROBADO). Tiempos en UTC; {@code fechaVisita} es un día de Lima.
 */
@Entity
@Table(name = "pase_visitante")
public class PaseVisitante {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Integer id;

    @Column(nullable = false, length = 80)
    private String nombres;

    @Column(nullable = false, length = 80)
    private String apellidos;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "tipo_documento_id", nullable = false)
    private TipoDocumento tipoDocumento;

    @Column(name = "numero_documento", nullable = false, length = 15)
    private String numeroDocumento;

    @Column(length = 100)
    private String empresa;

    @Column(nullable = false, length = 255)
    private String motivo;

    @Column(name = "fecha_visita", nullable = false)
    private LocalDate fechaVisita;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "estado_pase_id", nullable = false)
    private EstadoPase estado;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "registrado_por", nullable = false)
    private Usuario registradoPor;

    @Column(name = "registrado_en", nullable = false)
    private LocalDateTime registradoEn;

    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "revisado_por")
    private Usuario revisadoPor;

    @Column(name = "revisado_en")
    private LocalDateTime revisadoEn;

    @Column(name = "motivo_rechazo", length = 255)
    private String motivoRechazo;

    protected PaseVisitante() {
        // requerido por JPA
    }

    /** Un miembro invita a un visitante: el pase queda PENDIENTE hasta que lo revise el administrador. */
    public static PaseVisitante solicitar(Usuario invitante, String nombres, String apellidos,
            TipoDocumento tipoDocumento, String numeroDocumento, String motivo, LocalDate fechaVisita,
            EstadoPase pendiente, LocalDateTime ahoraUtc) {
        PaseVisitante p = new PaseVisitante();
        p.nombres = nombres;
        p.apellidos = apellidos;
        p.tipoDocumento = tipoDocumento;
        p.numeroDocumento = numeroDocumento;
        p.motivo = motivo;
        p.fechaVisita = fechaVisita;
        p.estado = pendiente;
        p.registradoPor = invitante;
        p.registradoEn = ahoraUtc;
        return p;
    }

    /**
     * El administrador registra a un visitante externo de una empresa: el pase nace
     * APROBADO y revisado por él mismo (sección 6.5). El QR lo crea el servicio.
     */
    public static PaseVisitante crearExterno(Usuario administrador, String nombres, String apellidos,
            TipoDocumento tipoDocumento, String numeroDocumento, String empresa, String motivo,
            LocalDate fechaVisita, EstadoPase aprobado, LocalDateTime ahoraUtc) {
        PaseVisitante p = new PaseVisitante();
        p.nombres = nombres;
        p.apellidos = apellidos;
        p.tipoDocumento = tipoDocumento;
        p.numeroDocumento = numeroDocumento;
        p.empresa = empresa;
        p.motivo = motivo;
        p.fechaVisita = fechaVisita;
        p.estado = aprobado;
        p.registradoPor = administrador;
        p.registradoEn = ahoraUtc;
        p.revisadoPor = administrador;
        p.revisadoEn = ahoraUtc;
        return p;
    }

    /** PENDIENTE -> APROBADO, por el administrador. El QR lo crea el servicio. */
    public void aprobar(Usuario administrador, EstadoPase aprobado, LocalDateTime ahoraUtc) {
        revisar(administrador, aprobado, ahoraUtc);
    }

    /** PENDIENTE -> RECHAZADO, con motivo obligatorio (CHECK chk_pase_motivo_rechazo). */
    public void rechazar(Usuario administrador, EstadoPase rechazado, String motivo, LocalDateTime ahoraUtc) {
        revisar(administrador, rechazado, ahoraUtc);
        this.motivoRechazo = motivo;
    }

    private void revisar(Usuario administrador, EstadoPase nuevo, LocalDateTime ahoraUtc) {
        if (!estaPendiente()) {
            throw new IllegalStateException("Solo un pase PENDIENTE se puede revisar");
        }
        this.estado = nuevo;
        this.revisadoPor = administrador;
        this.revisadoEn = ahoraUtc;
    }

    public boolean estaPendiente() {
        return estado.getId() == EstadoPase.PENDIENTE;
    }

    public boolean estaAprobado() {
        return estado.getId() == EstadoPase.APROBADO;
    }

    /** Lo registró el administrador para una empresa (visitante externo). */
    public boolean esExterno() {
        return empresa != null;
    }

    /** PENDIENTE -> ANULADO, por el invitante (regla 6.5.5). */
    public void anular(EstadoPase anulado) {
        if (!estaPendiente()) {
            throw new IllegalStateException("Solo un pase PENDIENTE se puede anular");
        }
        this.estado = anulado;
    }

    /** Compara por id: no carga el proxy del usuario. */
    public boolean fueRegistradoPor(Usuario usuario) {
        return registradoPor.getId().equals(usuario.getId());
    }

    public Integer getId() {
        return id;
    }

    public String getNombres() {
        return nombres;
    }

    public String getApellidos() {
        return apellidos;
    }

    public TipoDocumento getTipoDocumento() {
        return tipoDocumento;
    }

    public String getNumeroDocumento() {
        return numeroDocumento;
    }

    public String getEmpresa() {
        return empresa;
    }

    public String getMotivo() {
        return motivo;
    }

    public LocalDate getFechaVisita() {
        return fechaVisita;
    }

    public EstadoPase getEstado() {
        return estado;
    }

    public Usuario getRegistradoPor() {
        return registradoPor;
    }

    public LocalDateTime getRegistradoEn() {
        return registradoEn;
    }

    public Usuario getRevisadoPor() {
        return revisadoPor;
    }

    public LocalDateTime getRevisadoEn() {
        return revisadoEn;
    }

    public String getMotivoRechazo() {
        return motivoRechazo;
    }
}
