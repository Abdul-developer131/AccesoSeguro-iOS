package pe.com.novaandina.accesoseguro.dto;

import java.time.format.DateTimeFormatter;

import pe.com.novaandina.accesoseguro.entity.EstadoPase;
import pe.com.novaandina.accesoseguro.entity.PaseVisitante;
import pe.com.novaandina.accesoseguro.entity.Usuario;

/** Un pase de visitante tal como lo muestra el portal (textos listos para la vista). */
public record PaseFila(
        Integer id,
        String visitante,
        String documento,
        String empresa,
        String motivo,
        String fechaVisita,
        String estado,
        String responsable,
        String motivoRechazo,
        boolean pendiente,
        boolean aprobado,
        boolean externo) {

    private static final DateTimeFormatter FECHA = DateTimeFormatter.ofPattern("dd/MM/yyyy");

    public static PaseFila desde(PaseVisitante p) {
        Usuario r = p.getRegistradoPor();
        String responsable = r.getNombres() + " " + r.getApellidos() + " (" + capitalizar(r.getRol().getNombre()) + ")";
        return new PaseFila(p.getId(), p.getNombres() + " " + p.getApellidos(),
                tipoCorto(p.getTipoDocumento().getNombre()) + " " + p.getNumeroDocumento(),
                p.getEmpresa(), p.getMotivo(), p.getFechaVisita().format(FECHA),
                capitalizar(p.getEstado().getNombre()), responsable, p.getMotivoRechazo(),
                p.getEstado().getId() == EstadoPase.PENDIENTE, p.getEstado().getId() == EstadoPase.APROBADO,
                p.esExterno());
    }

    private static String tipoCorto(String tipo) {
        return switch (tipo) {
            case "CARNE_EXTRANJERIA" -> "C.E.";
            case "PASAPORTE" -> "Pasaporte";
            default -> tipo;
        };
    }

    private static String capitalizar(String texto) {
        return texto.charAt(0) + texto.substring(1).toLowerCase();
    }
}
