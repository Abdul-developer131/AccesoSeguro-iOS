package pe.com.novaandina.accesoseguro.config;

import java.time.Clock;
import java.time.ZoneId;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * Reloj de la aplicación.
 *
 * <p>Los servicios piden la hora a este {@link Clock} en lugar de llamar a
 * {@code LocalDateTime.now()} directamente. Así todo el sistema usa la misma
 * referencia (UTC, sección 9.5) y en las pruebas se puede fijar la hora.
 */
@Configuration
public class TiempoConfig {

    /** Zona horaria del instituto, para comparar la vigencia (regla 6.1.7). */
    /**
     * Formato de los instantes en el JSON: siempre 3 decimales y Z (UTC).
     * Sin un patrón fijo, un instante con milisegundos 000 saldría sin decimales
     * y ISO8601DateFormatter en Swift (con .withFractionalSeconds) no lo leería.
     */
    public static final String FORMATO_INSTANTE = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'";

    public static final ZoneId ZONA_LIMA = ZoneId.of("America/Lima");

    @Bean
    Clock reloj() {
        return Clock.systemUTC();
    }
}
