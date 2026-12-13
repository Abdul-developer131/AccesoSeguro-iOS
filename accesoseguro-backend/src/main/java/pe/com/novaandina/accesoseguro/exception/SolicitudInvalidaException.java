package pe.com.novaandina.accesoseguro.exception;

public class SolicitudInvalidaException extends RuntimeException {
    private final DatoInvalido dato;

    public SolicitudInvalidaException(DatoInvalido dato) {
        super(dato.getMensaje());
        this.dato = dato;
    }

    public DatoInvalido getDato() {
        return dato;
    }
}
