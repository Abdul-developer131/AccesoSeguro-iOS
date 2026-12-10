package pe.com.novaandina.accesoseguro.portal;

import java.time.Clock;
import java.time.LocalDate;
import java.util.List;

import org.springframework.security.authentication.AuthenticationProvider;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.security.authentication.DisabledException;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.authority.SimpleGrantedAuthority;

import pe.com.novaandina.accesoseguro.config.TiempoConfig;
import pe.com.novaandina.accesoseguro.entity.Usuario;
import pe.com.novaandina.accesoseguro.repository.UsuarioRepository;

/**
 * Inicio de sesión del portal (sección 7.3): Firebase dice quién es (correo y
 * contraseña) y MySQL decide si puede entrar (rol ADMINISTRADOR, activo y vigente),
 * igual que en la API (reglas 6.1.1 y 6.1.2).
 *
 * <p>No se declara como bean: se registra solo en la cadena de seguridad del portal,
 * para no mezclarse con la autenticación por token de la API.
 */
public class ProveedorAdmin implements AuthenticationProvider {

    private static final String NO_ES_ADMIN = "Esta cuenta no es de administración. El portal es solo para administradores.";

    private final FirebaseLogin firebase;
    private final UsuarioRepository usuarios;
    private final Clock reloj;

    public ProveedorAdmin(FirebaseLogin firebase, UsuarioRepository usuarios, Clock reloj) {
        this.firebase = firebase;
        this.usuarios = usuarios;
        this.reloj = reloj;
    }

    @Override
    public Authentication authenticate(Authentication datos) {
        String correo = datos.getName().strip();
        String clave = String.valueOf(datos.getCredentials());
        String uid = firebase.uid(correo, clave);

        Usuario usuario = usuarios.findByFirebaseUid(uid)
                .orElseThrow(() -> new BadCredentialsException(NO_ES_ADMIN));
        if (!usuario.esAdministrador()) {
            throw new BadCredentialsException(NO_ES_ADMIN);
        }
        LocalDate hoyEnLima = LocalDate.now(reloj.withZone(TiempoConfig.ZONA_LIMA));
        if (!usuario.estaActivo() || !usuario.estaVigente(hoyEnLima)) {
            throw new DisabledException("La cuenta está inactiva o no vigente.");
        }

        var sesion = new AdminSesion(usuario.getId(), usuario.getNombres() + " " + usuario.getApellidos());
        return UsernamePasswordAuthenticationToken.authenticated(sesion, null,
                List.of(new SimpleGrantedAuthority("ROLE_ADMINISTRADOR")));
    }

    @Override
    public boolean supports(Class<?> tipo) {
        return UsernamePasswordAuthenticationToken.class.isAssignableFrom(tipo);
    }
}
