package pe.com.novaandina.accesoseguro.dto;

import jakarta.validation.constraints.NotBlank;

/** Cuerpo de POST /api/accesos/confirmar. */
public record ConfirmarSolicitud(@NotBlank String token) {
}
