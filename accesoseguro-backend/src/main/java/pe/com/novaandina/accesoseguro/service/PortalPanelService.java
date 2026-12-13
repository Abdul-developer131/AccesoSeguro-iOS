package pe.com.novaandina.accesoseguro.service;

import java.time.Clock;
import java.time.Duration;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.TreeMap;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import pe.com.novaandina.accesoseguro.config.TiempoConfig;
import pe.com.novaandina.accesoseguro.dto.EventoFila;
import pe.com.novaandina.accesoseguro.entity.MotivoDenegacion;
import pe.com.novaandina.accesoseguro.repository.EventoAccesoRepository;
import pe.com.novaandina.accesoseguro.repository.MotivoDenegacionRepository;
import pe.com.novaandina.accesoseguro.repository.PaseVisitanteRepository;
import pe.com.novaandina.accesoseguro.repository.UsuarioRepository;

/** Panel del portal: estadísticas del día y de los últimos 7 días (sección 7.3). */
@Service
public class PortalPanelService {

    public static final int DIAS = 7;
    private static final short SUPLANTACION = 6;
    private static final DateTimeFormatter ETIQUETA_DIA =
            DateTimeFormatter.ofPattern("EEE dd/MM", Locale.forLanguageTag("es-PE"));

    private final EventoAccesoRepository eventos;
    private final MotivoDenegacionRepository motivos;
    private final PaseVisitanteRepository pases;
    private final UsuarioRepository usuarios;
    private final Clock reloj;

    public PortalPanelService(EventoAccesoRepository eventos, MotivoDenegacionRepository motivos,
            PaseVisitanteRepository pases, UsuarioRepository usuarios, Clock reloj) {
        this.eventos = eventos;
        this.motivos = motivos;
        this.pases = pases;
        this.usuarios = usuarios;
        this.reloj = reloj;
    }

    /** Barras de un día: {@code pct...} es el ancho relativo al día con más eventos. */
    public record Dia(String etiqueta, LocalDate fecha, int ingresos, int denegados, int pctIngresos, int pctDenegados) {
    }

    public record MotivoCuenta(String id, String texto, int cantidad, int pct) {
    }

    public record Panel(LocalDate hoy, LocalDate inicioSemana, int ingresosHoy, int denegadosHoy,
            int suplantacionesHoy, long pasesPendientes, long cuentasSinUsar, List<Dia> semana,
            List<MotivoCuenta> motivosSemana, int denegadosSemana, String tiempoPromedio, int decisionesSemana) {
    }

    @Transactional(readOnly = true)
    public Panel panel() {
        LocalDate hoy = LocalDate.now(reloj.withZone(TiempoConfig.ZONA_LIMA));
        LocalDate inicio = hoy.minusDays(DIAS - 1L);
        LocalDateTime desde = PortalEventoService.inicioDelDia(inicio);
        LocalDateTime hasta = PortalEventoService.inicioDelDia(hoy.plusDays(1));

        // Eventos de la semana agrupados por día de Lima y por motivo.
        Map<LocalDate, int[]> porDia = new TreeMap<>();
        for (int i = 0; i < DIAS; i++) {
            porDia.put(inicio.plusDays(i), new int[2]);
        }
        Map<Short, Integer> porMotivo = new HashMap<>();
        int suplantacionesHoy = 0;
        for (Object[] fila : eventos.resumen(desde, hasta)) {
            LocalDate dia = ((LocalDateTime) fila[0]).atOffset(ZoneOffset.UTC)
                    .atZoneSameInstant(TiempoConfig.ZONA_LIMA).toLocalDate();
            Short motivo = (Short) fila[1];
            int[] cuenta = porDia.get(dia);
            if (cuenta == null) {
                continue;
            }
            if (motivo == null) {
                cuenta[0]++;
            } else {
                cuenta[1]++;
                porMotivo.merge(motivo, 1, Integer::sum);
                if (motivo == SUPLANTACION && dia.equals(hoy)) {
                    suplantacionesHoy++;
                }
            }
        }

        int maximo = porDia.values().stream().mapToInt(c -> c[0] + c[1]).max().orElse(0);
        List<Dia> semana = new ArrayList<>();
        porDia.forEach((dia, c) -> semana.add(new Dia(ETIQUETA_DIA.format(dia), dia, c[0], c[1],
                porcentaje(c[0], maximo), porcentaje(c[1], maximo))));

        int denegadosSemana = porMotivo.values().stream().mapToInt(Integer::intValue).sum();
        int maximoMotivo = porMotivo.values().stream().mapToInt(Integer::intValue).max().orElse(0);
        List<MotivoCuenta> motivosSemana = new ArrayList<>();
        for (MotivoDenegacion m : motivos.findAll()) {
            int cantidad = porMotivo.getOrDefault(m.getId(), 0);
            if (cantidad > 0) {
                motivosSemana.add(new MotivoCuenta(m.getId().toString(), EventoFila.textoResultado(m.getNombre()),
                        cantidad, porcentaje(cantidad, maximoMotivo)));
            }
        }
        motivosSemana.sort((a, b) -> Integer.compare(b.cantidad(), a.cantidad()));

        // OBJ 3: promedio de (registrado_en - validado_en) en ingresos y suplantaciones.
        List<Object[]> decididos = eventos.decididos(desde, hasta);
        String tiempo = "—";
        if (!decididos.isEmpty()) {
            long totalMs = 0;
            for (Object[] fila : decididos) {
                totalMs += Duration.between((LocalDateTime) fila[0], (LocalDateTime) fila[1]).toMillis();
            }
            tiempo = String.format(Locale.US, "%.1f s", totalMs / 1000.0 / decididos.size());
        }

        int[] deHoy = porDia.get(hoy);
        return new Panel(hoy, inicio, deHoy[0], deHoy[1], suplantacionesHoy, pases.pendientes(),
                usuarios.sinPrimerIngreso(), semana, motivosSemana, denegadosSemana, tiempo, decididos.size());
    }

    private static int porcentaje(int valor, int maximo) {
        return maximo == 0 ? 0 : Math.round(valor * 100f / maximo);
    }
}
