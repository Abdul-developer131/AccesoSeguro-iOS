package pe.com.novaandina.accesoseguro.exception;

public class AccesoDenegadoException extends RuntimeException {
    private final MotivoRechazo motivo;

    public AccesoDenegadoException(MotivoRechazo motivo) {
        super(motivo.getMensaje());
        this.motivo = motivo;
    }

    public MotivoRechazo getMotivo() {
        return motivo;
    }
}
