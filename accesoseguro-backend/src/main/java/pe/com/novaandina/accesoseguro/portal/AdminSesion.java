package pe.com.novaandina.accesoseguro.portal;

import java.io.Serializable;

/**
 * Administrador que inició sesión en el portal. Se guarda en la sesión HTTP
 * (por eso es Serializable) y es el "principal" de Spring Security.
 */
public record AdminSesion(Integer id, String nombre) implements Serializable {
}
