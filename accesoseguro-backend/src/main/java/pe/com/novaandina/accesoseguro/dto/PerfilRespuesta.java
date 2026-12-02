package pe.com.novaandina.accesoseguro.dto;

import java.time.LocalDate;

import pe.com.novaandina.accesoseguro.entity.Usuario;

/** Respuesta de GET /api/me. */
public record PerfilRespuesta(
        Integer id,
        String nombres,
        String apellidos,
        String correo,
        String codigoInstitucional,
        String rol,
        LocalDate fechaFinVigencia) {

    public static PerfilRespuesta desde(Usuario usuario) {
        return new PerfilRespuesta(
                usuario.getId(),
                usuario.getNombres(),
                usuario.getApellidos(),
                usuario.getCorreo(),
                usuario.getCodigoInstitucional(),
                usuario.getRol().getNombre(),
                usuario.getFechaFinVigencia());
    }
}
