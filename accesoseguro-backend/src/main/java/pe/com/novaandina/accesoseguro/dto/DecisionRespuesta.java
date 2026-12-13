package pe.com.novaandina.accesoseguro.dto;

import java.time.Instant;
import java.time.ZoneOffset;

import com.fasterxml.jackson.annotation.JsonFormat;

import pe.com.novaandina.accesoseguro.config.TiempoConfig;
import pe.com.novaandina.accesoseguro.entity.EventoAcceso;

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
