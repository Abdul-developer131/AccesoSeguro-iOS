package pe.com.novaandina.accesoseguro.entity;

import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

/** Catálogo ESTADO_QR (sección 9.1). Ids fijos: 1 EMITIDO, 2 VALIDADO, 3 CONSUMIDO. VENCIDO se deduce de vence_en. */
@Entity
@Table(name = "estado_qr")
public class EstadoQr {

    public static final short EMITIDO = 1;
    public static final short VALIDADO = 2;
    public static final short CONSUMIDO = 3;

    @Id
    @JdbcTypeCode(SqlTypes.TINYINT)
    private Short id;

    @Column(nullable = false, unique = true, length = 30)
    private String nombre;

    protected EstadoQr() {
        // requerido por JPA
    }

    public Short getId() {
        return id;
    }

    public String getNombre() {
        return nombre;
    }
}
