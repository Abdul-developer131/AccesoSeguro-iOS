package pe.com.novaandina.accesoseguro.exception;

public class FotoNoDisponibleException extends RuntimeException {
    public FotoNoDisponibleException(String ruta, Throwable causa) {
        super("No se pudo leer la foto " + ruta, causa);
    }
}
