package pe.com.novaandina.accesoseguro.service;

import java.time.Clock;
import java.time.LocalDate;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import pe.com.novaandina.accesoseguro.config.TiempoConfig;
import pe.com.novaandina.accesoseguro.entity.Usuario;
import pe.com.novaandina.accesoseguro.exception.AccesoDenegadoException;
import pe.com.novaandina.accesoseguro.exception.MotivoRechazo;
import pe.com.novaandina.accesoseguro.repository.UsuarioRepository;

/**
 * Decide si un usuario autenticado puede usar la API (reglas 6.1.2 y 6.1.5).
 * Firebase dice quién es; MySQL decide si está autorizado.
 * Lo reutilizan todos los servicios que atienden al usuario del token.
 */
@Service
public class CuentaService {

    private final UsuarioRepository usuarios;
    private final Clock reloj;

    public CuentaService(UsuarioRepository usuarios, Clock reloj) {
        this.usuarios = usuarios;
        this.reloj = reloj;
    }

    /**
     * Devuelve la cuenta si existe, está activa y vigente; si no, lanza
     * {@link AccesoDenegadoException} con el motivo.
     */
    @Transactional(readOnly = true)
    public Usuario cuentaHabilitada(String firebaseUid) {
        Usuario usuario = usuarios.findByFirebaseUid(firebaseUid)
                .orElseThrow(() -> new AccesoDenegadoException(MotivoRechazo.CUENTA_NO_REGISTRADA));

        if (!usuario.estaActivo()) {
            throw new AccesoDenegadoException(MotivoRechazo.CUENTA_INACTIVA);
        }

        LocalDate hoyEnLima = LocalDate.now(reloj.withZone(TiempoConfig.ZONA_LIMA));
        if (!usuario.estaVigente(hoyEnLima)) {
            throw new AccesoDenegadoException(MotivoRechazo.VIGENCIA_VENCIDA);
        }

        return usuario;
    }
}
