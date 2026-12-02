package pe.com.novaandina.accesoseguro.dto;

/** Formato único de error de la API: un código estable para la app y un mensaje para mostrar. */
public record ErrorRespuesta(String codigo, String mensaje) {
}
