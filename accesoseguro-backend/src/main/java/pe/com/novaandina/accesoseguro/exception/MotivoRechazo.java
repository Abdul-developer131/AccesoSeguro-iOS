package pe.com.novaandina.accesoseguro.exception;

/** Motivos por los que la API rechaza a un usuario autenticado (regla 6.1.5). */
public enum MotivoRechazo {

    CUENTA_NO_REGISTRADA("Tu cuenta no está registrada en el sistema. Acércate a administración."),
    CUENTA_INACTIVA("Tu cuenta está inactiva. Acércate a administración."),
    VIGENCIA_VENCIDA("Tu matrícula o contrato no está vigente. Acércate a administración."),
    ROL_NO_PERMITIDO("Tu rol no tiene permiso para esta operación.");

    private final String mensaje;

    MotivoRechazo(String mensaje) {
        this.mensaje = mensaje;
    }

    public String getMensaje() {
        return mensaje;
    }
}
