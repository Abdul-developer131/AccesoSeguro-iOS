package pe.com.novaandina.accesoseguro.controller;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;
import pe.com.novaandina.accesoseguro.dto.PaseRespuesta;
import pe.com.novaandina.accesoseguro.dto.PaseSolicitud;
import pe.com.novaandina.accesoseguro.service.PaseService;

@RestController
@RequestMapping("/api/pases")
public class PaseController {
    private final PaseService pases;

    public PaseController(PaseService pases) {
        this.pases = pases;
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    PaseRespuesta solicitar(@AuthenticationPrincipal Jwt token, @Valid @RequestBody PaseSolicitud solicitud) {
        return pases.solicitar(token.getSubject(), solicitud);
    }

    @GetMapping
    List<PaseRespuesta> listar(@AuthenticationPrincipal Jwt token) {
        return pases.listar(token.getSubject());
    }

    @PostMapping("/{id}/anular")
    PaseRespuesta anular(@AuthenticationPrincipal Jwt token, @PathVariable Integer id) {
        return pases.anular(token.getSubject(), id);
    }
}
