package pe.com.novaandina.accesoseguro.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record RechazarSolicitud(@NotBlank String token, @Size(max = 255) String observacion) {
}
