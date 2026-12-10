package pe.com.novaandina.accesoseguro.dto;

import java.time.Instant;
import java.time.ZoneOffset;

import com.fasterxml.jackson.annotation.JsonFormat;

import pe.com.novaandina.accesoseguro.config.TiempoConfig;
import pe.com.novaandina.accesoseguro.entity.EventoAcceso;
import pe.com.novaandina.accesoseguro.entity.Usuario;

/**
 * Un evento de "Mis accesos" (GET /api/me/accesos).
 * {@code resultado}: INGRESO o el motivo de la denegación (QR_VENCIDO, SUPLANTACION...).
 */
public record AccesoPropioRespuesta(
        Long id,
        @JsonFormat(pattern = TiempoConfig.FORMATO_INSTANTE, timezone = "UTC") Instant registradoEn,
        String resultado,
        String portero) {

    public static AccesoPropioRespuesta desde(EventoAcceso e) {
        Usuario p = e.getPortero();
        return new AccesoPropioRespuesta(e.getId(), e.getRegistradoEn().toInstant(ZoneOffset.UTC),
                e.esIngreso() ? "INGRESO" : e.getMotivo().getNombre(), p.getNombres() + " " + p.getApellidos());
    }
}
