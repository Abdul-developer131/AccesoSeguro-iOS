package pe.com.novaandina.accesoseguro.exception;

/** Datos de una solicitud que una regla de negocio rechaza (400). */
public enum DatoInvalido {

    TIPO_DOCUMENTO_INVALIDO("El tipo de documento no existe."),
    DOCUMENTO_INVALIDO("El DNI debe tener 8 dígitos; el carné de extranjería o el pasaporte, de 6 a 12 letras o números."),
    FECHA_VISITA_INVALIDA("La fecha de la visita debe ser desde hoy y hasta dentro de 30 días."),
    MOTIVO_RECHAZO_VACIO("Escribe el motivo del rechazo (máximo 255 caracteres).");

    private final String mensaje;

    DatoInvalido(String mensaje) {
        this.mensaje = mensaje;
    }

    public String getMensaje() {
        return mensaje;
    }
}
