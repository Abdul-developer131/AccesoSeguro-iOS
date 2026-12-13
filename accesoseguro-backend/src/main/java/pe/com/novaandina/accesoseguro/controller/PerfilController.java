package pe.com.novaandina.accesoseguro.controller;

import java.util.List;

import org.springframework.http.CacheControl;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import pe.com.novaandina.accesoseguro.dto.AccesoPropioRespuesta;
import pe.com.novaandina.accesoseguro.dto.PerfilRespuesta;
import pe.com.novaandina.accesoseguro.service.PerfilService;

@RestController
@RequestMapping("/api")
public class PerfilController {
    private final PerfilService perfiles;

    public PerfilController(PerfilService perfiles) {
        this.perfiles = perfiles;
    }

    @GetMapping("/me")
    PerfilRespuesta perfil(@AuthenticationPrincipal Jwt token) {
        return perfiles.obtenerPerfil(token.getSubject());
    }

    @GetMapping("/me/accesos")
    List<AccesoPropioRespuesta> misAccesos(@AuthenticationPrincipal Jwt token) {
        return perfiles.misAccesos(token.getSubject());
    }

    @GetMapping("/me/foto")
    ResponseEntity<byte[]> miFoto(@AuthenticationPrincipal Jwt token) {
        return ResponseEntity.ok()
                .contentType(MediaType.IMAGE_JPEG)
                .cacheControl(CacheControl.noStore())
                .body(perfiles.miFoto(token.getSubject()));
    }
}
