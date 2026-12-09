package pe.com.novaandina.accesoseguro.dto;

import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.fasterxml.jackson.annotation.JsonInclude;

import pe.com.novaandina.accesoseguro.config.TiempoConfig;
import pe.com.novaandina.accesoseguro.entity.CodigoQr;
import pe.com.novaandina.accesoseguro.entity.PaseVisitante;

/**
 * Un pase de visitante tal como lo ve su invitante ("Mis invitaciones").
 * {@code qr} solo viene si el pase está aprobado; {@code motivoRechazo}, si fue rechazado.
 * Los campos nulos no se envían.
 */
@JsonInclude(JsonInclude.Include.NON_NULL)
public record PaseRespuesta(
        Integer id,
        String nombres,
        String apellidos,
        String tipoDocumento,
        String numeroDocumento,
        String motivo,
        @JsonFormat(pattern = "yyyy-MM-dd") LocalDate fechaVisita,
        String estado,
        String motivoRechazo,
        @JsonFormat(pattern = TiempoConfig.FORMATO_INSTANTE, timezone = "UTC") Instant registradoEn,
        Qr qr) {

    /** QR del pase para compartirlo con el visitante; {@code usado} si ya pasó por la puerta. */
    public record Qr(
            String token,
            @JsonFormat(pattern = TiempoConfig.FORMATO_INSTANTE, timezone = "UTC") Instant venceEn,
            boolean usado) {
    }

    /** @param qr el QR del pase, o null si no tiene (pendiente, rechazado o anulado) */
    public static PaseRespuesta desde(PaseVisitante p, CodigoQr qr) {
        Qr datosQr = qr == null ? null
                : new Qr(qr.getToken(), qr.getVenceEn().toInstant(ZoneOffset.UTC), !qr.estaEmitido());
        return new PaseRespuesta(p.getId(), p.getNombres(), p.getApellidos(), p.getTipoDocumento().getNombre(),
                p.getNumeroDocumento(), p.getMotivo(), p.getFechaVisita(), p.getEstado().getNombre(),
                p.getMotivoRechazo(), p.getRegistradoEn().toInstant(ZoneOffset.UTC), datosQr);
    }
}
