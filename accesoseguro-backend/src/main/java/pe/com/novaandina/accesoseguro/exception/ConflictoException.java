package pe.com.novaandina.accesoseguro.exception;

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
