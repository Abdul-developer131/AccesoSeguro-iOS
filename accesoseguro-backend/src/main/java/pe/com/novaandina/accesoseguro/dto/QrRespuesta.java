package pe.com.novaandina.accesoseguro.dto;

import java.time.Instant;
import java.time.ZoneOffset;

import com.fasterxml.jackson.annotation.JsonFormat;

import pe.com.novaandina.accesoseguro.config.TiempoConfig;
import pe.com.novaandina.accesoseguro.entity.CodigoQr;

/**
 * Respuesta de POST /api/qr.
 *
 * <p>La app debe hacer la cuenta regresiva con {@code vigenciaSegundos} desde que
 * recibe la respuesta, no comparando {@code venceEn} con el reloj del iPhone (regla 6.2.7).
 */
public record QrRespuesta(
        String token,
        @JsonFormat(pattern = TiempoConfig.FORMATO_INSTANTE, timezone = "UTC") Instant generadoEn,
        @JsonFormat(pattern = TiempoConfig.FORMATO_INSTANTE, timezone = "UTC") Instant venceEn,
        long vigenciaSegundos) {

    public static QrRespuesta desde(CodigoQr qr, long vigenciaSegundos) {
        return new QrRespuesta(
                qr.getToken(),
                qr.getGeneradoEn().toInstant(ZoneOffset.UTC),
                qr.getVenceEn().toInstant(ZoneOffset.UTC),
                vigenciaSegundos);
    }
}
