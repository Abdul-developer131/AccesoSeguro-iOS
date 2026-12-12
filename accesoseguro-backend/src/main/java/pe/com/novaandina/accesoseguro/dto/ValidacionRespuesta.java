package pe.com.novaandina.accesoseguro.dto;

import java.time.Instant;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.fasterxml.jackson.annotation.JsonInclude;

import pe.com.novaandina.accesoseguro.config.TiempoConfig;
import pe.com.novaandina.accesoseguro.model.Denegacion;

/**
 * Respuesta de POST /api/accesos/validar (siempre 200).
 * <ul>
 * <li>VALIDADO con tipo MIEMBRO: titular, fotoMiniatura (JPEG en Base64),
 * confirmarAntesDe; si la cuenta ya entró antes, ultimoIngreso, y si tuvo un rechazo
 * por suplantación reciente, ultimaSuplantacion (alerta, no bloquea).</li>
 * <li>VALIDADO con tipo VISITANTE: visitante (sin foto: el portero lo compara
 * con el DNI físico, sección 6.5) y confirmarAntesDe.</li>
 * <li>DENEGADO: motivo y mensaje.</li>
 * </ul>
 * Los campos nulos no se envían.
 */
@JsonInclude(JsonInclude.Include.NON_NULL)
public record ValidacionRespuesta(
        String resultado,
        String tipo,
        String motivo,
        String mensaje,
        Titular titular,
        Visitante visitante,
        String fotoMiniatura,
        @JsonFormat(pattern = TiempoConfig.FORMATO_INSTANTE, timezone = "UTC") Instant ultimoIngreso,
        @JsonFormat(pattern = TiempoConfig.FORMATO_INSTANTE, timezone = "UTC") Instant ultimaSuplantacion,
        @JsonFormat(pattern = TiempoConfig.FORMATO_INSTANTE, timezone = "UTC") Instant confirmarAntesDe) {

    public record Titular(String nombres, String apellidos, String rol, String codigoInstitucional) {
    }

    /**
     * Datos del pase. {@code empresa} solo para externos. {@code responsable}: el miembro
     * que invitó o el administrador que registró al externo.
     */
    @JsonInclude(JsonInclude.Include.NON_NULL)
    public record Visitante(String nombres, String apellidos, String tipoDocumento, String numeroDocumento,
            String empresa, String motivo, Titular responsable) {
    }

    public static ValidacionRespuesta validado(Titular titular, String fotoMiniatura, Instant ultimoIngreso,
            Instant ultimaSuplantacion, Instant confirmarAntesDe) {
        return new ValidacionRespuesta("VALIDADO", "MIEMBRO", null, null, titular, null, fotoMiniatura,
                ultimoIngreso, ultimaSuplantacion, confirmarAntesDe);
    }

    public static ValidacionRespuesta visitanteValidado(Visitante visitante, Instant confirmarAntesDe) {
        return new ValidacionRespuesta("VALIDADO", "VISITANTE", null, null, null, visitante, null, null, null,
                confirmarAntesDe);
    }

    public static ValidacionRespuesta denegado(Denegacion motivo) {
        return new ValidacionRespuesta("DENEGADO", null, motivo.name(), motivo.getMensaje(), null, null, null,
                null, null, null);
    }
}
