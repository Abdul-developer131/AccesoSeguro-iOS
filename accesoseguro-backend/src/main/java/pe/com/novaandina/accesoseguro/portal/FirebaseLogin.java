package pe.com.novaandina.accesoseguro.portal;

import java.util.Map;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.MediaType;
import org.springframework.security.authentication.AuthenticationServiceException;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.stereotype.Component;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;

import com.fasterxml.jackson.annotation.JsonIgnoreProperties;

/**
 * Valida correo y contraseña con la API REST de Firebase Authentication
 * (accounts:signInWithPassword), igual que hace el SDK en la app (sección 7.3).
 * La contraseña no se guarda en ningún lado: solo pasa a Firebase.
 */
@Component
public class FirebaseLogin {

    private final RestClient cliente = RestClient.create("https://identitytoolkit.googleapis.com");
    private final String apiKey;

    public FirebaseLogin(@Value("${firebase.api-key}") String apiKey) {
        this.apiKey = apiKey;
    }

    /** Devuelve el UID de Firebase de la cuenta, o lanza una excepción de autenticación con el motivo. */
    public String uid(String correo, String clave) {
        try {
            Respuesta respuesta = cliente.post()
                    .uri("/v1/accounts:signInWithPassword?key={clave}", apiKey)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(Map.of("email", correo, "password", clave, "returnSecureToken", false))
                    .retrieve()
                    .body(Respuesta.class);
            if (respuesta == null || respuesta.localId() == null) {
                throw new AuthenticationServiceException("Firebase respondió algo inesperado.");
            }
            return respuesta.localId();
        } catch (RestClientResponseException e) {
            // 400: correo o contraseña incorrectos, cuenta deshabilitada o demasiados intentos.
            throw new BadCredentialsException("Correo o contraseña incorrectos.");
        } catch (ResourceAccessException e) {
            throw new AuthenticationServiceException("No se pudo conectar con Firebase. Revisa la conexión a internet.");
        }
    }

    @JsonIgnoreProperties(ignoreUnknown = true)
    record Respuesta(String localId) {
    }
}
