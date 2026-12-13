package pe.com.novaandina.accesoseguro.dto;

import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.fasterxml.jackson.annotation.JsonInclude;

import pe.com.novaandina.accesoseguro.config.TiempoConfig;
import pe.com.novaandina.accesoseguro.entity.CodigoQr;
import pe.com.novaandina.accesoseguro.entity.PaseVisitante;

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
    public record Qr(
            String token,
            @JsonFormat(pattern = TiempoConfig.FORMATO_INSTANTE, timezone = "UTC") Instant venceEn,
            boolean usado) {
    }

    public static PaseRespuesta desde(PaseVisitante p, CodigoQr qr) {
        Qr datosQr = qr == null ? null
                : new Qr(qr.getToken(), qr.getVenceEn().toInstant(ZoneOffset.UTC), !qr.estaEmitido());
        return new PaseRespuesta(p.getId(), p.getNombres(), p.getApellidos(), p.getTipoDocumento().getNombre(),
                p.getNumeroDocumento(), p.getMotivo(), p.getFechaVisita(), p.getEstado().getNombre(),
                p.getMotivoRechazo(), p.getRegistradoEn().toInstant(ZoneOffset.UTC), datosQr);
    }
}
