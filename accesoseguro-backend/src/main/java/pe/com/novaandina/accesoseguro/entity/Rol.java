package pe.com.novaandina.accesoseguro.entity;

import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "rol")
public class Rol {
    public static final short ESTUDIANTE = 1;
    public static final short DOCENTE = 2;
    public static final short PERSONAL = 3;
    public static final short SEGURIDAD = 4;
    public static final short ADMINISTRADOR = 5;

    @Id
    @JdbcTypeCode(SqlTypes.TINYINT)
    private Short id;

    @Column(nullable = false, unique = true, length = 30)
    private String nombre;

    protected Rol() {
    }

    public Short getId() {
        return id;
    }

    public String getNombre() {
        return nombre;
    }
}
