package pe.com.novaandina.accesoseguro.dto;

import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;

import pe.com.novaandina.accesoseguro.config.TiempoConfig;
import pe.com.novaandina.accesoseguro.entity.CodigoQr;
import pe.com.novaandina.accesoseguro.entity.EventoAcceso;
import pe.com.novaandina.accesoseguro.entity.Usuario;

/**
 * Una fila de la bitácora del portal. La hora va en hora de Lima. {@code usuarioId} solo
 * existe si el QR era el carnet de un miembro (para enlazar a su ficha).
 */
public record EventoFila(
        Long id,
        String fechaHora,
        String persona,
        String detalle,
        String resultado,
        boolean ingreso,
        String portero,
        String observacion,
        boolean visitante,
        Integer usuarioId) {

    private static final DateTimeFormatter FORMATO = DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm:ss");

    public static EventoFila desde(EventoAcceso e) {
        // Persona y detalle se arman igual que en "Mi turno" de la app.
        LecturaTurnoRespuesta lectura = LecturaTurnoRespuesta.desde(e);
        String fecha = e.getRegistradoEn().atOffset(ZoneOffset.UTC)
                .atZoneSameInstant(TiempoConfig.ZONA_LIMA).format(FORMATO);
        CodigoQr qr = e.getCodigoQr();
        Integer usuarioId = qr != null && !qr.esDeVisitante() ? qr.getUsuario().getId() : null;
        Usuario portero = e.getPortero();
        return new EventoFila(e.getId(), fecha, lectura.persona(), lectura.detalle(),
                textoResultado(lectura.resultado()), e.esIngreso(),
                portero.getNombres() + " " + portero.getApellidos(), e.getObservacion(),
                lectura.esVisitante(), usuarioId);
    }

    /** INGRESO o el nombre del motivo, en palabras para el administrador. */
    public static String textoResultado(String codigo) {
        return switch (codigo) {
            case "INGRESO" -> "Ingreso";
            case "QR_INVALIDO" -> "QR no reconocido";
            case "QR_VENCIDO" -> "QR vencido";
            case "QR_USADO" -> "QR ya usado";
            case "CUENTA_INACTIVA" -> "Cuenta inactiva";
            case "VIGENCIA_VENCIDA" -> "Vigencia vencida";
            case "SUPLANTACION" -> "Suplantación";
            case "PASE_FUERA_DE_FECHA" -> "Pase fuera de fecha";
            case "RESPONSABLE_NO_HABILITADO" -> "Responsable no habilitado";
            default -> codigo;
        };
    }
}
