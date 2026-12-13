package pe.com.novaandina.accesoseguro.entity;

import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "estado_pase")
public class EstadoPase {
    public static final short PENDIENTE = 1;
    public static final short APROBADO = 2;
    public static final short RECHAZADO = 3;
    public static final short ANULADO = 4;

    @Id
    @JdbcTypeCode(SqlTypes.TINYINT)
    private Short id;

    @Column(nullable = false, unique = true, length = 30)
    private String nombre;

    protected EstadoPase() {
    }

    public Short getId() {
        return id;
    }

    public String getNombre() {
        return nombre;
    }
}
