package pe.com.novaandina.accesoseguro.dto;

import jakarta.validation.constraints.NotBlank;

public record ValidarSolicitud(@NotBlank String token) {
}
