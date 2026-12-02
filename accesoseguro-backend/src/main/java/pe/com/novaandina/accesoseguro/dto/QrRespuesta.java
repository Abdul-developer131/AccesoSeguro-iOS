package pe.com.novaandina.accesoseguro.dto;

import java.time.Instant;
import java.time.ZoneOffset;

import com.fasterxml.jackson.annotation.JsonFormat;

import pe.com.novaandina.accesoseguro.entity.CodigoQr;

/**
 * Respuesta de POST /api/qr.
 *
 * <p>Las fechas salen siempre con 3 decimales y Z (p. ej. 2026-12-02T12:00:00.000Z):
 * sin el patrón, un instante con milisegundos 000 saldría sin decimales y
 * ISO8601DateFormatter en Swift (con .withFractionalSeconds) no lo leería.
 *
 * <p>La app debe hacer la cuenta regresiva con {@code vigenciaSegundos} desde que
 * recibe la respuesta, no comparando {@code venceEn} con el reloj del iPhone (regla 6.2.7).
 */
public record QrRespuesta(
        String token,
        @JsonFormat(pattern = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", timezone = "UTC") Instant generadoEn,
        @JsonFormat(pattern = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", timezone = "UTC") Instant venceEn,
        long vigenciaSegundos) {

    public static QrRespuesta desde(CodigoQr qr, long vigenciaSegundos) {
        return new QrRespuesta(
                qr.getToken(),
                qr.getGeneradoEn().toInstant(ZoneOffset.UTC),
                qr.getVenceEn().toInstant(ZoneOffset.UTC),
                vigenciaSegundos);
    }
}
