package pe.com.novaandina.accesoseguro.config;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.web.SecurityFilterChain;

/**
 * Seguridad de la API REST.
 *
 * <p>La API no tiene sesiones ni formularios: cada petición debe traer el ID token
 * de Firebase en la cabecera {@code Authorization: Bearer <token>}. Spring Security
 * lo valida como JWT con la configuración de {@code application.properties}.
 */
@Configuration
public class SeguridadConfig {

    @Bean
    SecurityFilterChain cadenaDeSeguridad(HttpSecurity http) throws Exception {
        http
            // CSRF protege formularios de navegador que dependen de cookies de sesión.
            // Esta API se autentica con un token en la cabecera, no con cookies,
            // así que CSRF no aplica.
            .csrf(AbstractHttpConfigurer::disable)
            // Sin estado: no se crea sesión HTTP; cada petición se valida por su token.
            .sessionManagement(sesion -> sesion.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            // Toda ruta exige un token válido. Las reglas por rol vendrán después.
            .authorizeHttpRequests(rutas -> rutas.anyRequest().authenticated())
            // Validar el token como JWT (firma, iss, aud, exp).
            .oauth2ResourceServer(servidor -> servidor.jwt(Customizer.withDefaults()));
        return http.build();
    }
}
