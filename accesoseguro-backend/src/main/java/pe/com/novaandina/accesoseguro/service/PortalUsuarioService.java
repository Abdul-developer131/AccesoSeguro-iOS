package pe.com.novaandina.accesoseguro.service;

import java.time.Clock;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.util.List;

import org.springframework.data.domain.Limit;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import pe.com.novaandina.accesoseguro.config.TiempoConfig;
import pe.com.novaandina.accesoseguro.dto.EventoFila;
import pe.com.novaandina.accesoseguro.entity.EstadoUsuario;
import pe.com.novaandina.accesoseguro.entity.Usuario;
import pe.com.novaandina.accesoseguro.repository.EstadoUsuarioRepository;
import pe.com.novaandina.accesoseguro.repository.EventoAccesoRepository;
import pe.com.novaandina.accesoseguro.repository.UsuarioRepository;

/**
 * Usuarios del portal (sección 7.3): buscar, ver la ficha, activar o desactivar y cambiar
 * la vigencia. El alta de usuarios queda como trabajo futuro (sección 5).
 */
@Service
public class PortalUsuarioService {

    public static final int POR_PAGINA = 50;
    private static final int EVENTOS_EN_FICHA = 10;
    private static final DateTimeFormatter FECHA = DateTimeFormatter.ofPattern("dd/MM/yyyy");
    private static final DateTimeFormatter FECHA_HORA = DateTimeFormatter.ofPattern("dd/MM/yyyy HH:mm");

    private final UsuarioRepository usuarios;
    private final EstadoUsuarioRepository estados;
    private final EventoAccesoRepository eventos;
    private final FotoService fotos;
    private final Clock reloj;

    public PortalUsuarioService(UsuarioRepository usuarios, EstadoUsuarioRepository estados,
            EventoAccesoRepository eventos, FotoService fotos, Clock reloj) {
        this.usuarios = usuarios;
        this.estados = estados;
        this.eventos = eventos;
        this.fotos = fotos;
        this.reloj = reloj;
    }

    /** Fila de la lista y datos de la ficha. */
    public record UsuarioFila(Integer id, String nombre, String correo, String codigo, String documento, String rol,
            boolean activo, LocalDate vigencia, String vigenciaTexto, boolean vigente, String primerIngreso,
            boolean administrador) {
    }

    @Transactional(readOnly = true)
    public Page<UsuarioFila> buscar(String texto, Short rolId, Short estadoId, int pagina) {
        String patron = texto == null || texto.isBlank() ? null : "%" + texto.strip().toLowerCase() + "%";
        LocalDate hoy = hoyEnLima();
        return usuarios.buscar(rolId, estadoId, patron, PageRequest.of(Math.max(pagina, 0), POR_PAGINA))
                .map(u -> fila(u, hoy));
    }

    @Transactional(readOnly = true)
    public UsuarioFila ficha(Integer id) {
        return fila(usuario(id), hoyEnLima());
    }

    /** Últimos eventos hechos con los QR de la cuenta (solo miembros tienen QR). */
    @Transactional(readOnly = true)
    public List<EventoFila> ultimosEventos(Integer id) {
        return eventos.deUsuario(usuario(id), Limit.of(EVENTOS_EN_FICHA)).stream().map(EventoFila::desde).toList();
    }

    /**
     * Activa o desactiva la cuenta. Es la revocación inmediata: la siguiente llamada de esa
     * cuenta a la API recibe 403 CUENTA_INACTIVA. El administrador no puede desactivarse a sí mismo.
     */
    @Transactional
    public UsuarioFila cambiarEstado(Integer adminId, Integer id, boolean activo) {
        if (!activo && id.equals(adminId)) {
            throw new IllegalArgumentException("No puedes desactivar tu propia cuenta: te quedarías fuera del portal.");
        }
        Usuario u = usuario(id);
        u.cambiarEstado(estados.getReferenceById(activo ? EstadoUsuario.ACTIVO : EstadoUsuario.INACTIVO));
        return fila(u, hoyEnLima());
    }

    /** Nueva fecha fin de vigencia (inclusiva). Una fecha pasada deja la cuenta vencida desde ya. */
    @Transactional
    public UsuarioFila cambiarVigencia(Integer id, LocalDate fecha) {
        if (fecha == null) {
            throw new IllegalArgumentException("Elige la nueva fecha de vigencia.");
        }
        Usuario u = usuario(id);
        u.cambiarVigencia(fecha);
        return fila(u, hoyEnLima());
    }

    @Transactional(readOnly = true)
    public byte[] foto(Integer id) {
        return fotos.miniatura(usuario(id).getFotoRuta());
    }

    private Usuario usuario(Integer id) {
        return usuarios.findById(id).orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
    }

    private LocalDate hoyEnLima() {
        return LocalDate.now(reloj.withZone(TiempoConfig.ZONA_LIMA));
    }

    private static UsuarioFila fila(Usuario u, LocalDate hoy) {
        String rol = u.getRol().getNombre();
        String primer = u.getPrimerIngresoEn() == null ? null
                : u.getPrimerIngresoEn().atOffset(ZoneOffset.UTC).atZoneSameInstant(TiempoConfig.ZONA_LIMA)
                        .format(FECHA_HORA);
        return new UsuarioFila(u.getId(), u.getNombres() + " " + u.getApellidos(), u.getCorreo(),
                u.getCodigoInstitucional(), tipoCorto(u.getTipoDocumento().getNombre()) + " " + u.getNumeroDocumento(),
                rol.charAt(0) + rol.substring(1).toLowerCase(), u.estaActivo(), u.getFechaFinVigencia(),
                u.getFechaFinVigencia().format(FECHA), u.estaVigente(hoy), primer, u.esAdministrador());
    }

    private static String tipoCorto(String tipo) {
        return switch (tipo) {
            case "CARNE_EXTRANJERIA" -> "C.E.";
            case "PASAPORTE" -> "Pasaporte";
            default -> tipo;
        };
    }
}
