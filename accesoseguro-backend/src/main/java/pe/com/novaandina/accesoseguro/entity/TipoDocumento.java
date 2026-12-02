package pe.com.novaandina.accesoseguro.entity;

import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

/** Catálogo TIPO_DOCUMENTO (sección 9.1). Ids fijos: 1 DNI, 2 CARNE_EXTRANJERIA, 3 PASAPORTE. */
@Entity
@Table(name = "tipo_documento")
public class TipoDocumento {

    // TINYINT UNSIGNED en MySQL: se indica el tipo JDBC para que
    // ddl-auto=validate lo reconozca (un Short se mapearía a SMALLINT).
    @Id
    @JdbcTypeCode(SqlTypes.TINYINT)
    private Short id;

    @Column(nullable = false, unique = true, length = 30)
    private String nombre;

    protected TipoDocumento() {
        // requerido por JPA
    }

    public Short getId() {
        return id;
    }

    public String getNombre() {
        return nombre;
    }
}
