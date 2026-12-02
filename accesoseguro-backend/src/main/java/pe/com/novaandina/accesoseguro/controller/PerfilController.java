package pe.com.novaandina.accesoseguro.controller;

import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import pe.com.novaandina.accesoseguro.dto.PerfilRespuesta;
import pe.com.novaandina.accesoseguro.service.PerfilService;

@RestController
@RequestMapping("/api")
public class PerfilController {

    private final PerfilService perfiles;

    public PerfilController(PerfilService perfiles) {
        this.perfiles = perfiles;
    }

    /** Perfil del usuario autenticado. El "sub" del token es su firebase_uid. */
    @GetMapping("/me")
    PerfilRespuesta perfil(@AuthenticationPrincipal Jwt token) {
        return perfiles.obtenerPerfil(token.getSubject());
    }
}
