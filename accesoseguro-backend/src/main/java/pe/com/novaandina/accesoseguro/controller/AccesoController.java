package pe.com.novaandina.accesoseguro.controller;

import java.util.List;

import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import jakarta.validation.Valid;
import pe.com.novaandina.accesoseguro.dto.ConfirmarSolicitud;
import pe.com.novaandina.accesoseguro.dto.DecisionRespuesta;
import pe.com.novaandina.accesoseguro.dto.LecturaTurnoRespuesta;
import pe.com.novaandina.accesoseguro.dto.RechazarSolicitud;
import pe.com.novaandina.accesoseguro.dto.ValidacionRespuesta;
import pe.com.novaandina.accesoseguro.dto.ValidarSolicitud;
import pe.com.novaandina.accesoseguro.service.AccesoService;

@RestController
@RequestMapping("/api/accesos")
public class AccesoController {
    private final AccesoService accesos;

    public AccesoController(AccesoService accesos) {
        this.accesos = accesos;
    }

    @PostMapping("/validar")
    ValidacionRespuesta validar(@AuthenticationPrincipal Jwt token, @Valid @RequestBody ValidarSolicitud solicitud) {
        return accesos.validar(token.getSubject(), solicitud.token());
    }

    @PostMapping("/confirmar")
    DecisionRespuesta confirmar(@AuthenticationPrincipal Jwt token, @Valid @RequestBody ConfirmarSolicitud solicitud) {
        return accesos.confirmar(token.getSubject(), solicitud.token());
    }

    @PostMapping("/rechazar")
    DecisionRespuesta rechazar(@AuthenticationPrincipal Jwt token, @Valid @RequestBody RechazarSolicitud solicitud) {
        return accesos.rechazar(token.getSubject(), solicitud.token(), solicitud.observacion());
    }

    @GetMapping("/turno")
    List<LecturaTurnoRespuesta> turno(@AuthenticationPrincipal Jwt token) {
        return accesos.turno(token.getSubject());
    }
}
