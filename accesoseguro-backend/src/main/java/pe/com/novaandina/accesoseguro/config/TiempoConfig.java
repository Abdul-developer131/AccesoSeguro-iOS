package pe.com.novaandina.accesoseguro.config;

import java.time.Clock;
import java.time.ZoneId;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
public class TiempoConfig {
    public static final String FORMATO_INSTANTE = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'";

    public static final ZoneId ZONA_LIMA = ZoneId.of("America/Lima");

    @Bean
    Clock reloj() {
        return Clock.systemUTC();
    }
}
