package pe.com.novaandina.accesoseguro.dto;

import java.time.LocalDate;

import org.springframework.format.annotation.DateTimeFormat;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/**
 * Formulario del portal para el pase de un visitante externo (sección 6.5).
 * Es una clase con getters y setters (no un record) porque Thymeleaf enlaza
 * cada campo del formulario con th:field.
 */
public class PaseExternoForm {

    @NotBlank(message = "Escribe los nombres.")
    @Size(max = 80)
    private String nombres;

    @NotBlank(message = "Escribe los apellidos.")
    @Size(max = 80)
    private String apellidos;

    @NotNull
    private Short tipoDocumentoId = 1;

    @NotBlank(message = "Escribe el número de documento.")
    @Size(max = 15)
    private String numeroDocumento;

    @NotBlank(message = "Escribe la empresa.")
    @Size(max = 100)
    private String empresa;

    @NotBlank(message = "Escribe el motivo de la visita.")
    @Size(max = 255)
    private String motivo;

    @NotNull(message = "Elige la fecha de la visita.")
    @DateTimeFormat(iso = DateTimeFormat.ISO.DATE)
    private LocalDate fechaVisita;

    public PaseExternoForm() {
    }

    public PaseExternoForm(LocalDate fechaVisita) {
        this.fechaVisita = fechaVisita;
    }

    public String getNombres() { return nombres; }
    public void setNombres(String nombres) { this.nombres = nombres; }
    public String getApellidos() { return apellidos; }
    public void setApellidos(String apellidos) { this.apellidos = apellidos; }
    public Short getTipoDocumentoId() { return tipoDocumentoId; }
    public void setTipoDocumentoId(Short tipoDocumentoId) { this.tipoDocumentoId = tipoDocumentoId; }
    public String getNumeroDocumento() { return numeroDocumento; }
    public void setNumeroDocumento(String numeroDocumento) { this.numeroDocumento = numeroDocumento; }
    public String getEmpresa() { return empresa; }
    public void setEmpresa(String empresa) { this.empresa = empresa; }
    public String getMotivo() { return motivo; }
    public void setMotivo(String motivo) { this.motivo = motivo; }
    public LocalDate getFechaVisita() { return fechaVisita; }
    public void setFechaVisita(LocalDate fechaVisita) { this.fechaVisita = fechaVisita; }
}
