package pe.com.novaandina.accesoseguro.model;

/**
 * Motivos de acceso denegado en la puerta, con el id fijo del catálogo
 * MOTIVO_DENEGACION y el mensaje que ve el portero (regla 6.3).
 */
public enum Denegacion {

    QR_INVALIDO(1, "El código no es un QR de AccesoSeguro."),
    QR_VENCIDO(2, "El QR venció. Pide que genere uno nuevo."),
    QR_USADO(3, "Este QR ya fue usado."),
    CUENTA_INACTIVA(4, "La cuenta está inactiva. Debe acercarse a administración."),
    VIGENCIA_VENCIDA(5, "La matrícula o el contrato no está vigente. Debe acercarse a administración."),
    SUPLANTACION(6, "Acceso rechazado: la persona no coincide con la foto."),
    PASE_FUERA_DE_FECHA(7, "El pase es para otro día. Solo vale en la fecha de la visita."),
    RESPONSABLE_NO_HABILITADO(8, "Quien registró el pase ya no está habilitado. El pase no es válido.");

    private final short id;
    private final String mensaje;

    Denegacion(int id, String mensaje) {
        this.id = (short) id;
        this.mensaje = mensaje;
    }

    public short getId() {
        return id;
    }

    public String getMensaje() {
        return mensaje;
    }
}
