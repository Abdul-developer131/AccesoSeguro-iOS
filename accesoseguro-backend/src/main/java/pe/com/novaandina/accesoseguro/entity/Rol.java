package pe.com.novaandina.accesoseguro.entity;

import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

/** Catálogo ROL (sección 9.1). Ids fijos: 1 ESTUDIANTE, 2 DOCENTE, 3 PERSONAL, 4 SEGURIDAD, 5 ADMINISTRADOR. */
@Entity
@Table(name = "rol")
public class Rol {

    public static final short ESTUDIANTE = 1;
    public static final short DOCENTE = 2;
    public static final short PERSONAL = 3;
    public static final short SEGURIDAD = 4;
    public static final short ADMINISTRADOR = 5;

    // TINYINT UNSIGNED en MySQL: se indica el tipo JDBC para que
    // ddl-auto=validate lo reconozca (un Short se mapearía a SMALLINT).
    @Id
    @JdbcTypeCode(SqlTypes.TINYINT)
    private Short id;

    @Column(nullable = false, unique = true, length = 30)
    private String nombre;

    protected Rol() {
        // requerido por JPA
    }

    public Short getId() {
        return id;
    }

    public String getNombre() {
        return nombre;
    }
}
