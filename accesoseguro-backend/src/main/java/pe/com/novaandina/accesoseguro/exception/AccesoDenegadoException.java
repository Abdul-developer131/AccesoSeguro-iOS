package pe.com.novaandina.accesoseguro.exception;

/**
 * El token es válido (sabemos quién es), pero la cuenta no puede usar la API.
 * Se responde 403; un token inválido lo rechaza antes Spring Security con 401.
 */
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
