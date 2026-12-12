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

    /** Cuántos eventos devuelve "Mis accesos". */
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

    /**
     * "Mis accesos" (sección 8.1): ingresos y también los intentos denegados con la
     * cuenta, por ejemplo una suplantación. Solo para miembros (tienen carnet QR).
     */
    @Transactional(readOnly = true)
    public List<AccesoPropioRespuesta> misAccesos(String firebaseUid) {
        Usuario usuario = cuentas.cuentaHabilitada(firebaseUid);
        if (!usuario.esMiembro()) {
            throw new AccesoDenegadoException(MotivoRechazo.ROL_NO_PERMITIDO);
        }
        return eventos.deUsuario(usuario, Limit.of(MAXIMO_ACCESOS)).stream()
                .map(AccesoPropioRespuesta::desde).toList();
    }

    /**
     * "Mi perfil" (sección 8.1): miniatura de la foto propia, la misma que ve el portero
     * al validar. Solo para miembros.
     */
    @Transactional(readOnly = true)
    public byte[] miFoto(String firebaseUid) {
        Usuario usuario = cuentas.cuentaHabilitada(firebaseUid);
        if (!usuario.esMiembro()) {
            throw new AccesoDenegadoException(MotivoRechazo.ROL_NO_PERMITIDO);
        }
        return fotos.miniatura(usuario.getFotoRuta());
    }
}
