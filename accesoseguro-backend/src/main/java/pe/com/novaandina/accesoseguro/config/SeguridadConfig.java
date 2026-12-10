package pe.com.novaandina.accesoseguro.config;

import java.time.Clock;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.annotation.Order;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.web.SecurityFilterChain;

import pe.com.novaandina.accesoseguro.portal.FirebaseLogin;
import pe.com.novaandina.accesoseguro.portal.ProveedorAdmin;
import pe.com.novaandina.accesoseguro.repository.UsuarioRepository;

/**
 * Dos cadenas de seguridad independientes (sección 7.3):
 * <ol>
 * <li>Portal del administrador ({@code /admin/**}): formulario de login, sesión con
 * cookie y protección CSRF, porque es un navegador.</li>
 * <li>API REST (todo lo demás): sin sesión; cada petición trae el ID token de Firebase.</li>
 * </ol>
 * Spring Security usa la primera cadena cuya ruta coincide; por eso el portal va primero.
 */
@Configuration
public class SeguridadConfig {

    @Bean
    @Order(1)
    SecurityFilterChain cadenaDelPortal(HttpSecurity http, FirebaseLogin firebase, UsuarioRepository usuarios,
            Clock reloj) throws Exception {
        http
            .securityMatcher("/admin/**")
            // El proveedor solo vale para esta cadena: no interviene en la API.
            .authenticationProvider(new ProveedorAdmin(firebase, usuarios, reloj))
            .authorizeHttpRequests(rutas -> rutas
                .requestMatchers("/admin/login", "/admin/css/**").permitAll()
                .anyRequest().hasRole("ADMINISTRADOR"))
            // CSRF queda activo (valor por defecto): la sesión va en una cookie.
            .formLogin(login -> login
                .loginPage("/admin/login")
                .loginProcessingUrl("/admin/login")
                .usernameParameter("correo")
                .passwordParameter("clave")
                .defaultSuccessUrl("/admin/pases", true)
                .failureUrl("/admin/login?error")
                .permitAll())
            .logout(salir -> salir
                .logoutUrl("/admin/logout")
                .logoutSuccessUrl("/admin/login?salio"));
        return http.build();
    }

    @Bean
    @Order(2)
    SecurityFilterChain cadenaDeLaApi(HttpSecurity http) throws Exception {
        http
            // CSRF protege formularios de navegador que dependen de cookies de sesión.
            // Esta API se autentica con un token en la cabecera, no con cookies,
            // así que CSRF no aplica.
            .csrf(AbstractHttpConfigurer::disable)
            // Sin estado: no se crea sesión HTTP; cada petición se valida por su token.
            .sessionManagement(sesion -> sesion.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            // Toda ruta exige un token válido; cada servicio verifica además el rol.
            // /error es la página de error de Spring Boot: sin esto, un error del portal
            // se vería como un 401 vacío.
            .authorizeHttpRequests(rutas -> rutas
                .requestMatchers("/error").permitAll()
                .anyRequest().authenticated())
            // Validar el token como JWT (firma, iss, aud, exp).
            .oauth2ResourceServer(servidor -> servidor.jwt(Customizer.withDefaults()));
        return http.build();
    }
}
