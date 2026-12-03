package pe.com.novaandina.accesoseguro.dto;

import jakarta.validation.constraints.NotBlank;

/** Cuerpo de POST /api/accesos/validar: el texto que Vision leyó del QR. */
public record ValidarSolicitud(@NotBlank String token) {
}
