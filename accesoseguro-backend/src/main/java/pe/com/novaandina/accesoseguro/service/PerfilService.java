package pe.com.novaandina.accesoseguro.service;

import java.time.Clock;
import java.time.LocalDateTime;
import java.util.List;

import org.springframework.data.domain.Limit;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import pe.com.novaandina.accesoseguro.dto.AccesoPropioRespuesta;
import pe.com.novaandina.accesoseguro.dto.PerfilRespuesta;
import pe.com.novaandina.accesoseguro.entity.Usuario;
import pe.com.novaandina.accesoseguro.exception.AccesoDenegadoException;
import pe.com.novaandina.accesoseguro.exception.MotivoRechazo;
import pe.com.novaandina.accesoseguro.repository.EventoAccesoRepository;

@Service
public class PerfilService {
    private static final int MAXIMO_ACCESOS = 50;

    private final CuentaService cuentas;
    private final EventoAccesoRepository eventos;
    private final FotoService fotos;
    private final Clock reloj;

    public PerfilService(CuentaService cuentas, EventoAccesoRepository eventos, FotoService fotos, Clock reloj) {
        this.cuentas = cuentas;
        this.eventos = eventos;
        this.fotos = fotos;
        this.reloj = reloj;
    }

    @Transactional
    public PerfilRespuesta obtenerPerfil(String firebaseUid) {
        Usuario usuario = cuentas.cuentaHabilitada(firebaseUid);
        // Primer inicio de sesión de la cuenta (regla 6.1.3).
        usuario.registrarPrimerIngreso(LocalDateTime.now(reloj));
        return PerfilRespuesta.desde(usuario);
    }

    @Transactional(readOnly = true)
    public List<AccesoPropioRespuesta> misAccesos(String firebaseUid) {
        Usuario usuario = cuentas.cuentaHabilitada(firebaseUid);
        if (!usuario.esMiembro()) {
            throw new AccesoDenegadoException(MotivoRechazo.ROL_NO_PERMITIDO);
        }
        return eventos.deUsuario(usuario, Limit.of(MAXIMO_ACCESOS)).stream()
                .map(AccesoPropioRespuesta::desde).toList();
    }

    @Transactional(readOnly = true)
    public byte[] miFoto(String firebaseUid) {
        Usuario usuario = cuentas.cuentaHabilitada(firebaseUid);
        if (!usuario.esMiembro()) {
            throw new AccesoDenegadoException(MotivoRechazo.ROL_NO_PERMITIDO);
        }
        return fotos.miniatura(usuario.getFotoRuta());
    }
}
