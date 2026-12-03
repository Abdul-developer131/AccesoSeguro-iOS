package pe.com.novaandina.accesoseguro.exception;

/** Motivos por los que no se puede confirmar o rechazar un QR (409, sin evento). */
public enum Conflicto {

    QR_NO_ENCONTRADO("El QR no existe."),
    QR_NO_VALIDADO("Primero hay que validar el QR."),
    VALIDADO_POR_OTRO_PORTERO("Este QR lo validó otro portero; solo él puede confirmarlo o rechazarlo."),
    VENTANA_VENCIDA("Pasó el tiempo para decidir. Pide que genere un QR nuevo."),
    DECISION_DISTINTA("Este QR ya tiene otra decisión registrada.");

    private final String mensaje;

    Conflicto(String mensaje) {
        this.mensaje = mensaje;
    }

    public String getMensaje() {
        return mensaje;
    }
}
