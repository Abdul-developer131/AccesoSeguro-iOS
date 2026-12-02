package pe.com.novaandina.accesoseguro.service;

import java.time.Clock;
import java.time.LocalDateTime;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import pe.com.novaandina.accesoseguro.dto.PerfilRespuesta;
import pe.com.novaandina.accesoseguro.entity.Usuario;

@Service
public class PerfilService {

    private final CuentaService cuentas;
    private final Clock reloj;

    public PerfilService(CuentaService cuentas, Clock reloj) {
        this.cuentas = cuentas;
        this.reloj = reloj;
    }

    /**
     * Perfil del usuario del token. En la primera llamada registra
     * {@code primer_ingreso_en} (regla 6.1.3).
     */
    @Transactional
    public PerfilRespuesta obtenerPerfil(String firebaseUid) {
        Usuario usuario = cuentas.cuentaHabilitada(firebaseUid);
        // Hibernate detecta el cambio y hace el UPDATE al confirmar la transacción.
        usuario.registrarPrimerIngreso(LocalDateTime.now(reloj));
        return PerfilRespuesta.desde(usuario);
    }
}
