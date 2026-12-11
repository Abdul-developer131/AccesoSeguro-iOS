package pe.com.novaandina.accesoseguro.dto;

import java.time.Instant;
import java.time.ZoneOffset;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.fasterxml.jackson.annotation.JsonInclude;

import pe.com.novaandina.accesoseguro.config.TiempoConfig;
import pe.com.novaandina.accesoseguro.entity.CodigoQr;
import pe.com.novaandina.accesoseguro.entity.EventoAcceso;
import pe.com.novaandina.accesoseguro.entity.PaseVisitante;
import pe.com.novaandina.accesoseguro.entity.Usuario;

/**
 * Una lectura de "Mi turno" (GET /api/accesos/turno).
 * {@code resultado}: INGRESO o el motivo (SUPLANTACION, QR_USADO, QR_INVALIDO...).
 * Los campos nulos no se envían.
 */
@JsonInclude(JsonInclude.Include.NON_NULL)
public record LecturaTurnoRespuesta(
        Long id,
        @JsonFormat(pattern = TiempoConfig.FORMATO_INSTANTE, timezone = "UTC") Instant registradoEn,
        String persona,
        String detalle,
        String resultado,
        String observacion,
        boolean esVisitante) {

    public static LecturaTurnoRespuesta desde(EventoAcceso e) {
        String resultado = e.esIngreso() ? "INGRESO" : e.getMotivo().getNombre();
        Instant cuando = e.getRegistradoEn().toInstant(ZoneOffset.UTC);
        CodigoQr qr = e.getCodigoQr();
        if (qr == null) {
            // El token leído no existía (QR_INVALIDO): no hay titular.
            return new LecturaTurnoRespuesta(e.getId(), cuando, "QR no reconocido", null, resultado, null, false);
        }
        if (qr.esDeVisitante()) {
            PaseVisitante p = qr.getPase();
            String detalle = "Visitante · " + tipoCorto(p.getTipoDocumento().getNombre()) + " " + p.getNumeroDocumento()
                    + (p.getEmpresa() != null ? " · " + p.getEmpresa() : "");
            return new LecturaTurnoRespuesta(e.getId(), cuando, p.getNombres() + " " + p.getApellidos(), detalle,
                    resultado, e.getObservacion(), true);
        }
        Usuario u = qr.getUsuario();
        String rol = u.getRol().getNombre();
        String detalle = rol.charAt(0) + rol.substring(1).toLowerCase()
                + (u.getCodigoInstitucional() != null ? " · " + u.getCodigoInstitucional() : "");
        return new LecturaTurnoRespuesta(e.getId(), cuando, u.getNombres() + " " + u.getApellidos(), detalle,
                resultado, e.getObservacion(), false);
    }

    private static String tipoCorto(String tipo) {
        return switch (tipo) {
            case "CARNE_EXTRANJERIA" -> "C.E.";
            case "PASAPORTE" -> "Pasaporte";
            default -> tipo;
        };
    }
}
