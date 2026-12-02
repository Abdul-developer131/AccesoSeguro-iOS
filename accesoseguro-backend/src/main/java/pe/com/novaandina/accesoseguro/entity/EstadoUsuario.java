package pe.com.novaandina.accesoseguro.entity;

import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

/** Catálogo ESTADO_USUARIO (sección 9.1). Ids fijos: 1 ACTIVO, 2 INACTIVO. */
@Entity
@Table(name = "estado_usuario")
public class EstadoUsuario {

    public static final short ACTIVO = 1;
    public static final short INACTIVO = 2;

    // TINYINT UNSIGNED en MySQL: se indica el tipo JDBC para que
    // ddl-auto=validate lo reconozca (un Short se mapearía a SMALLINT).
    @Id
    @JdbcTypeCode(SqlTypes.TINYINT)
    private Short id;

    @Column(nullable = false, unique = true, length = 30)
    private String nombre;

    protected EstadoUsuario() {
        // requerido por JPA
    }

    public Short getId() {
        return id;
    }

    public String getNombre() {
        return nombre;
    }
}
