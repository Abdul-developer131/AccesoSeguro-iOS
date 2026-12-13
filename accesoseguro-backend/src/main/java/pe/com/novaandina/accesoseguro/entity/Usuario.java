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
 * Cuenta de un miembro, portero o administrador (sección 9.2).
 *
 * <p>Los tiempos se guardan en UTC (sección 9.5).
 */
@Entity
@Table(name = "usuario")
public class Usuario {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Integer id;

    @Column(name = "firebase_uid", nullable = false, unique = true, length = 128)
    private String firebaseUid;

    @Column(nullable = false, unique = true, length = 254)
    private String correo;

    @Column(name = "codigo_institucional", unique = true, length = 20)
    private String codigoInstitucional;

    @Column(nullable = false, length = 80)
    private String nombres;

    @Column(nullable = false, length = 80)
    private String apellidos;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "tipo_documento_id", nullable = false)
    private TipoDocumento tipoDocumento;

    @Column(name = "numero_documento", nullable = false, length = 15)
    private String numeroDocumento;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "rol_id", nullable = false)
    private Rol rol;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "estado_usuario_id", nullable = false)
    private EstadoUsuario estado;

    @Column(name = "fecha_fin_vigencia", nullable = false)
    private LocalDate fechaFinVigencia;

    @Column(name = "foto_ruta", nullable = false, length = 255)
    private String fotoRuta;

    @Column(name = "primer_ingreso_en")
    private LocalDateTime primerIngresoEn;

    // Los llena MySQL (DEFAULT y ON UPDATE CURRENT_TIMESTAMP); la API solo los lee.
    @Column(name = "creado_en", nullable = false, insertable = false, updatable = false)
    private LocalDateTime creadoEn;

    @Column(name = "actualizado_en", nullable = false, insertable = false, updatable = false)
    private LocalDateTime actualizadoEn;

    protected Usuario() {
        // requerido por JPA
    }

    public boolean estaActivo() {
        return estado.getId() == EstadoUsuario.ACTIVO;
    }

    /** Estudiante, docente o personal: los únicos que tienen carnet QR (sección 9.3). */
    public boolean esMiembro() {
        short idRol = rol.getId();
        return idRol == Rol.ESTUDIANTE || idRol == Rol.DOCENTE || idRol == Rol.PERSONAL;
    }

    public boolean esPortero() {
        return rol.getId() == Rol.SEGURIDAD;
    }

    public boolean esAdministrador() {
        return rol.getId() == Rol.ADMINISTRADOR;
    }

    /** Vigencia inclusiva: puede entrar mientras hoy (en Lima) no pase la fecha fin (regla 6.1.7). */
    public boolean estaVigente(LocalDate hoyEnLima) {
        return !hoyEnLima.isAfter(fechaFinVigencia);
    }

    /** Portal: activar o desactivar la cuenta (revocación inmediata, regla 6.1.5). */
    public void cambiarEstado(EstadoUsuario nuevo) {
        this.estado = nuevo;
    }

    /** Portal: nueva fecha fin de vigencia (inclusiva, regla 6.1.7). */
    public void cambiarVigencia(LocalDate nuevaFecha) {
        this.fechaFinVigencia = nuevaFecha;
    }

    /** Registra el primer uso de la cuenta; las llamadas posteriores no lo cambian. */
    public void registrarPrimerIngreso(LocalDateTime ahoraUtc) {
        if (primerIngresoEn == null) {
            primerIngresoEn = ahoraUtc;
        }
    }

    public Integer getId() {
        return id;
    }

    public String getFirebaseUid() {
        return firebaseUid;
    }

    public String getCorreo() {
        return correo;
    }

    public String getCodigoInstitucional() {
        return codigoInstitucional;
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

    public Rol getRol() {
        return rol;
    }

    public EstadoUsuario getEstado() {
        return estado;
    }

    public LocalDate getFechaFinVigencia() {
        return fechaFinVigencia;
    }

    public String getFotoRuta() {
        return fotoRuta;
    }

    public LocalDateTime getPrimerIngresoEn() {
        return primerIngresoEn;
    }

    public LocalDateTime getCreadoEn() {
        return creadoEn;
    }

    public LocalDateTime getActualizadoEn() {
        return actualizadoEn;
    }
}
