package pe.com.novaandina.accesoseguro.dto;

import java.time.LocalDate;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/**
 * Cuerpo de POST /api/pases: un miembro invita a un visitante (sección 6.5).
 * La fecha va como "aaaa-mm-dd" y es un día de Lima.
 */
public record PaseSolicitud(
        @NotBlank @Size(max = 80) String nombres,
        @NotBlank @Size(max = 80) String apellidos,
        @NotNull Short tipoDocumentoId,
        @NotBlank @Size(max = 15) String numeroDocumento,
        @NotBlank @Size(max = 255) String motivo,
        @NotNull LocalDate fechaVisita) {
}
