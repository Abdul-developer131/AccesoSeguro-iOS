package pe.com.novaandina.accesoseguro.exception;

/** La operación choca con el estado actual del QR. Se responde 409. */
public class ConflictoException extends RuntimeException {

    private final Conflicto conflicto;

    public ConflictoException(Conflicto conflicto) {
        super(conflicto.getMensaje());
        this.conflicto = conflicto;
    }

    public Conflicto getConflicto() {
        return conflicto;
    }
}
