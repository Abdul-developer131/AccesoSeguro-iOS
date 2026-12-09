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

/** Pases de visitante del miembro autenticado (sección 6.5). */
@RestController
@RequestMapping("/api/pases")
public class PaseController {

    private final PaseService pases;

    public PaseController(PaseService pases) {
        this.pases = pases;
    }

    /** Invita a un visitante; el pase queda pendiente de aprobación. 201 porque crea un registro. */
    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    PaseRespuesta solicitar(@AuthenticationPrincipal Jwt token, @Valid @RequestBody PaseSolicitud solicitud) {
        return pases.solicitar(token.getSubject(), solicitud);
    }

    /** "Mis invitaciones", de la fecha de visita más reciente a la más antigua. */
    @GetMapping
    List<PaseRespuesta> listar(@AuthenticationPrincipal Jwt token) {
        return pases.listar(token.getSubject());
    }

    /** Anula un pase pendiente propio. */
    @PostMapping("/{id}/anular")
    PaseRespuesta anular(@AuthenticationPrincipal Jwt token, @PathVariable Integer id) {
        return pases.anular(token.getSubject(), id);
    }
}
