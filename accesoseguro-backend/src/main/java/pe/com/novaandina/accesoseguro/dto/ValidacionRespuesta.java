package pe.com.novaandina.accesoseguro.dto;

import java.time.Instant;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.fasterxml.jackson.annotation.JsonInclude;

import pe.com.novaandina.accesoseguro.config.TiempoConfig;
import pe.com.novaandina.accesoseguro.model.Denegacion;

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
