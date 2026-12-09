package pe.com.novaandina.accesoseguro.exception;

/** Un dato de la solicitud tiene el formato correcto pero no cumple una regla de negocio. Se responde 400. */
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
