package pe.com.novaandina.accesoseguro.exception;

/** La operación choca con el estado actual de un QR o de un pase (409, sin evento). */
public enum Conflicto {

    QR_NO_ENCONTRADO("El QR no existe."),
    QR_NO_VALIDADO("Primero hay que validar el QR."),
    VALIDADO_POR_OTRO_PORTERO("Este QR lo validó otro portero; solo él puede confirmarlo o rechazarlo."),
    VENTANA_VENCIDA("Pasó el tiempo para decidir. Pide que genere un QR nuevo."),
    DECISION_DISTINTA("Este QR ya tiene otra decisión registrada."),
    LIMITE_PASES("Ya tienes 3 pases para ese día. Anula uno pendiente o elige otra fecha."),
    PASE_NO_ENCONTRADO("El pase no existe o no es tuyo."),
    PASE_NO_ANULABLE("Solo se puede anular un pase pendiente."),
    PASE_INEXISTENTE("El pase no existe."),
    PASE_YA_REVISADO("Este pase ya fue revisado o anulado."),
    PASE_FECHA_PASADA("La fecha de la visita ya pasó; no se puede aprobar.");

    private final String mensaje;

    Conflicto(String mensaje) {
        this.mensaje = mensaje;
    }

    public String getMensaje() {
        return mensaje;
    }
}
