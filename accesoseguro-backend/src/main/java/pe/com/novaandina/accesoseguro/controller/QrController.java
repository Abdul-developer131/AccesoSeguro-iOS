package pe.com.novaandina.accesoseguro.controller;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import pe.com.novaandina.accesoseguro.dto.QrRespuesta;
import pe.com.novaandina.accesoseguro.service.QrService;

@RestController
@RequestMapping("/api")
public class QrController {

    private final QrService qrs;

    public QrController(QrService qrs) {
        this.qrs = qrs;
    }

    /** Emite un QR nuevo para el miembro autenticado; 201 porque crea un registro. */
    @PostMapping("/qr")
    @ResponseStatus(HttpStatus.CREATED)
    QrRespuesta emitir(@AuthenticationPrincipal Jwt token) {
        return qrs.emitir(token.getSubject());
    }
}
