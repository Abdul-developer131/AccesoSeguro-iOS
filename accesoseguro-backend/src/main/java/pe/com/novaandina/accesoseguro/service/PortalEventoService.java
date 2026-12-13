package pe.com.novaandina.accesoseguro.service;

import java.time.Clock;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.List;

import org.springframework.data.domain.Limit;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import pe.com.novaandina.accesoseguro.config.TiempoConfig;
import pe.com.novaandina.accesoseguro.dto.EventoFila;
import pe.com.novaandina.accesoseguro.entity.Usuario;
import pe.com.novaandina.accesoseguro.repository.EventoAccesoRepository;
import pe.com.novaandina.accesoseguro.repository.MotivoDenegacionRepository;
import pe.com.novaandina.accesoseguro.repository.UsuarioRepository;

/** Bitácora de ingresos y denegados del portal, con alertas de seguridad (sección 7.3, OBJ 2). */
@Service
public class PortalEventoService {

    public static final int POR_PAGINA = 50;
    /** Días hacia atrás de las alertas de seguridad. */
    public static final int DIAS_ALERTAS = 7;
    private static final int MAXIMO_ALERTAS = 20;

    private final EventoAccesoRepository eventos;
    private final MotivoDenegacionRepository motivos;
    private final UsuarioRepository usuarios;
    private final Clock reloj;

    public PortalEventoService(EventoAccesoRepository eventos, MotivoDenegacionRepository motivos,
            UsuarioRepository usuarios, Clock reloj) {
        this.eventos = eventos;
        this.motivos = motivos;
        this.usuarios = usuarios;
        this.reloj = reloj;
    }

    /**
     * Filtros de la bitácora. Fechas en hora de Lima (inclusivas). {@code resultado}: vacío
     * (todos), INGRESOS, DENEGADOS o el id de un motivo.
     */
    public record Filtro(LocalDate desde, LocalDate hasta, String resultado, Integer porteroId, String texto) {
    }

    public LocalDate hoyEnLima() {
        return LocalDate.now(reloj.withZone(TiempoConfig.ZONA_LIMA));
    }

    @Transactional(readOnly = true)
    public Page<EventoFila> buscar(Filtro f, int pagina) {
        LocalDate desde = f.desde();
        LocalDate hasta = f.hasta();
        if (hasta.isBefore(desde)) {
            LocalDate tmp = desde;
            desde = hasta;
            hasta = tmp;
        }
        Boolean ingreso = null;
        Short motivoId = null;
        String resultado = f.resultado() == null ? "" : f.resultado();
        switch (resultado) {
            case "" -> { }
            case "INGRESOS" -> ingreso = true;
            case "DENEGADOS" -> ingreso = false;
            default -> {
                try {
                    motivoId = Short.valueOf(resultado);
                } catch (NumberFormatException e) {
                    // valor desconocido: sin filtro
                }
            }
        }
        String texto = f.texto() == null || f.texto().isBlank() ? null
                : "%" + f.texto().strip().toLowerCase() + "%";
        return eventos.bitacora(inicioDelDia(desde), inicioDelDia(hasta.plusDays(1)), ingreso, motivoId,
                f.porteroId(), texto, PageRequest.of(Math.max(pagina, 0), POR_PAGINA))
                .map(EventoFila::desde);
    }

    /** Suplantaciones y QR no reconocidos de los últimos días. */
    @Transactional(readOnly = true)
    public List<EventoFila> alertas() {
        LocalDateTime desde = inicioDelDia(hoyEnLima().minusDays(DIAS_ALERTAS - 1L));
        return eventos.alertas(desde, Limit.of(MAXIMO_ALERTAS)).stream().map(EventoFila::desde).toList();
    }

    /** Opción del filtro "Resultado": id del motivo y su texto. */
    public record OpcionMotivo(String id, String texto) {
    }

    @Transactional(readOnly = true)
    public List<OpcionMotivo> motivos() {
        return motivos.findAll(Sort.by("id")).stream()
                .map(m -> new OpcionMotivo(m.getId().toString(), EventoFila.textoResultado(m.getNombre())))
                .toList();
    }

    @Transactional(readOnly = true)
    public List<Usuario> porteros() {
        return usuarios.porteros();
    }

    /** 00:00 de ese día en Lima, expresado en UTC como se guarda en la BD (sección 9.5). */
    static LocalDateTime inicioDelDia(LocalDate diaLima) {
        return diaLima.atStartOfDay(TiempoConfig.ZONA_LIMA).withZoneSameInstant(ZoneOffset.UTC).toLocalDateTime();
    }
}
