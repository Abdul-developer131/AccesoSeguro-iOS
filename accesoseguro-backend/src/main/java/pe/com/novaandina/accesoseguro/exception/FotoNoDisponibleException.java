package pe.com.novaandina.accesoseguro.exception;

/** No se pudo leer la miniatura del titular. Se responde 500 y se deshace la validación. */
public class FotoNoDisponibleException extends RuntimeException {

    public FotoNoDisponibleException(String ruta, Throwable causa) {
        super("No se pudo leer la foto " + ruta, causa);
    }
}
