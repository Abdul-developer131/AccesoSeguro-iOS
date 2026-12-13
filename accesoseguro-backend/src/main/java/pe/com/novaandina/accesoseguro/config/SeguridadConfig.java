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

@Configuration
public class SeguridadConfig {
    // Portal: login con formulario, sesión con cookie y CSRF.
    @Bean
    @Order(1)
    SecurityFilterChain cadenaDelPortal(HttpSecurity http, FirebaseLogin firebase, UsuarioRepository usuarios,
            Clock reloj) throws Exception {
        http
            .securityMatcher("/admin/**")
            .authenticationProvider(new ProveedorAdmin(firebase, usuarios, reloj))
            .authorizeHttpRequests(rutas -> rutas
                .requestMatchers("/admin/login", "/admin/css/**").permitAll()
                .anyRequest().hasRole("ADMINISTRADOR"))
            .formLogin(login -> login
                .loginPage("/admin/login")
                .loginProcessingUrl("/admin/login")
                .usernameParameter("correo")
                .passwordParameter("clave")
                .defaultSuccessUrl("/admin", true)
                .failureUrl("/admin/login?error")
                .permitAll())
            .logout(salir -> salir
                .logoutUrl("/admin/logout")
                .logoutSuccessUrl("/admin/login?salio"));
        return http.build();
    }

    // API: sin sesión; cada petición trae el ID token de Firebase.
    @Bean
    @Order(2)
    SecurityFilterChain cadenaDeLaApi(HttpSecurity http) throws Exception {
        http
            .csrf(AbstractHttpConfigurer::disable)
            .sessionManagement(sesion -> sesion.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .authorizeHttpRequests(rutas -> rutas
                .requestMatchers("/error").permitAll()
                .anyRequest().authenticated())
            .oauth2ResourceServer(servidor -> servidor.jwt(Customizer.withDefaults()));
        return http.build();
    }
}
