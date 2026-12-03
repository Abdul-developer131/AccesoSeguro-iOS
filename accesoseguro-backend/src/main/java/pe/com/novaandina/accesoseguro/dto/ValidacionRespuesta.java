package pe.com.novaandina.accesoseguro.dto;

import java.time.Instant;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.fasterxml.jackson.annotation.JsonInclude;

import pe.com.novaandina.accesoseguro.config.TiempoConfig;
import pe.com.novaandina.accesoseguro.model.Denegacion;

/**
 * Respuesta de POST /api/accesos/validar (siempre 200).
 * <ul>
 * <li>VALIDADO: titular, fotoMiniatura (JPEG en Base64), confirmarAntesDe y,
 * si la cuenta ya entró antes, ultimoIngreso.</li>
 * <li>DENEGADO: motivo y mensaje.</li>
 * </ul>
 * Los campos nulos no se envían.
 */
@JsonInclude(JsonInclude.Include.NON_NULL)
public record ValidacionRespuesta(
        String resultado,
        String motivo,
        String mensaje,
        Titular titular,
        String fotoMiniatura,
        @JsonFormat(pattern = TiempoConfig.FORMATO_INSTANTE, timezone = "UTC") Instant ultimoIngreso,
        @JsonFormat(pattern = TiempoConfig.FORMATO_INSTANTE, timezone = "UTC") Instant confirmarAntesDe) {

    public record Titular(String nombres, String apellidos, String rol, String codigoInstitucional) {
    }

    public static ValidacionRespuesta validado(Titular titular, String fotoMiniatura, Instant ultimoIngreso,
            Instant confirmarAntesDe) {
        return new ValidacionRespuesta("VALIDADO", null, null, titular, fotoMiniatura, ultimoIngreso,
                confirmarAntesDe);
    }

    public static ValidacionRespuesta denegado(Denegacion motivo) {
        return new ValidacionRespuesta("DENEGADO", motivo.name(), motivo.getMensaje(), null, null, null, null);
    }
}
