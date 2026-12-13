package pe.com.novaandina.accesoseguro.service;

import java.time.Clock;
import java.time.LocalDateTime;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import pe.com.novaandina.accesoseguro.dto.QrRespuesta;
import pe.com.novaandina.accesoseguro.entity.CodigoQr;
import pe.com.novaandina.accesoseguro.entity.EstadoQr;
import pe.com.novaandina.accesoseguro.entity.Usuario;
import pe.com.novaandina.accesoseguro.exception.AccesoDenegadoException;
import pe.com.novaandina.accesoseguro.exception.MotivoRechazo;
import pe.com.novaandina.accesoseguro.repository.CodigoQrRepository;
import pe.com.novaandina.accesoseguro.repository.EstadoQrRepository;

@Service
public class QrService {
    private final CuentaService cuentas;
    private final CodigoQrRepository codigos;
    private final EstadoQrRepository estados;
    private final Clock reloj;
    private final long vigenciaSegundos;

    public QrService(CuentaService cuentas, CodigoQrRepository codigos, EstadoQrRepository estados, Clock reloj,
            @Value("${accesoseguro.qr.vigencia-segundos}") long vigenciaSegundos) {
        if (vigenciaSegundos <= 0) {
            throw new IllegalArgumentException("accesoseguro.qr.vigencia-segundos debe ser mayor que 0");
        }
        this.cuentas = cuentas;
        this.codigos = codigos;
        this.estados = estados;
        this.reloj = reloj;
        this.vigenciaSegundos = vigenciaSegundos;
    }

    @Transactional
    public QrRespuesta emitir(String firebaseUid) {
        Usuario usuario = cuentas.cuentaHabilitada(firebaseUid);
        if (!usuario.esMiembro()) {
            throw new AccesoDenegadoException(MotivoRechazo.ROL_NO_PERMITIDO);
        }

        EstadoQr emitido = estados.getReferenceById(EstadoQr.EMITIDO);
        CodigoQr qr = CodigoQr.emitir(usuario, emitido, LocalDateTime.now(reloj), vigenciaSegundos);
        codigos.save(qr);
        return QrRespuesta.desde(qr, vigenciaSegundos);
    }
}
