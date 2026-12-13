package pe.com.novaandina.accesoseguro.portal;

import java.io.Serializable;

public record AdminSesion(Integer id, String nombre) implements Serializable {
}
