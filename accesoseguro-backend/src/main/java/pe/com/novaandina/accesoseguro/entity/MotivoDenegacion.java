package pe.com.novaandina.accesoseguro.entity;

import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

/** Catálogo MOTIVO_DENEGACION (sección 9.1). Los ids fijos están en {@link pe.com.novaandina.accesoseguro.model.Denegacion}. */
@Entity
@Table(name = "motivo_denegacion")
public class MotivoDenegacion {

    @Id
    @JdbcTypeCode(SqlTypes.TINYINT)
    private Short id;

    @Column(nullable = false, unique = true, length = 30)
    private String nombre;

    protected MotivoDenegacion() {
        // requerido por JPA
    }

    public Short getId() {
        return id;
    }

    public String getNombre() {
        return nombre;
    }
}
