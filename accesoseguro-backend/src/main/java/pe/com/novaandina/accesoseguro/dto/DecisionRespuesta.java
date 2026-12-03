package pe.com.novaandina.accesoseguro.dto;

import java.time.Instant;
import java.time.ZoneOffset;

import com.fasterxml.jackson.annotation.JsonFormat;

import pe.com.novaandina.accesoseguro.config.TiempoConfig;
import pe.com.novaandina.accesoseguro.entity.EventoAcceso;

/**
 * Respuesta de confirmar y rechazar. {@code yaRegistrado} es true cuando la
 * decisión ya existía y se devuelve la misma (reintento, regla 6.3.7).
 */
public record DecisionRespuesta(
        String resultado,
        @JsonFormat(pattern = TiempoConfig.FORMATO_INSTANTE, timezone = "UTC") Instant registradoEn,
        boolean yaRegistrado) {

    public static DecisionRespuesta desde(EventoAcceso evento, boolean yaRegistrado) {
        return new DecisionRespuesta(
                evento.esIngreso() ? "INGRESO" : "SUPLANTACION",
                evento.getRegistradoEn().toInstant(ZoneOffset.UTC),
                yaRegistrado);
    }
}
