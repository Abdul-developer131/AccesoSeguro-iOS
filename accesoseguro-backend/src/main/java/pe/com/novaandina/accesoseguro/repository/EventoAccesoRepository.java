package pe.com.novaandina.accesoseguro.repository;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import org.springframework.data.domain.Limit;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

import pe.com.novaandina.accesoseguro.entity.CodigoQr;
import pe.com.novaandina.accesoseguro.entity.EventoAcceso;
import pe.com.novaandina.accesoseguro.entity.Usuario;

public interface EventoAccesoRepository extends JpaRepository<EventoAcceso, Long> {

    /** Hora del último ingreso confirmado de la cuenta (regla 6.3.9); vacío si nunca entró. */
    @Query("select max(e.registradoEn) from EventoAcceso e where e.codigoQr.usuario = :usuario and e.motivo is null")
    Optional<LocalDateTime> ultimoIngreso(Usuario usuario);

    /**
     * Decisión del portero sobre un QR consumido: el ingreso (sin motivo) o la
     * SUPLANTACION (6). Se ignoran las denegaciones automáticas (p. ej. QR_USADO)
     * que se registran si alguien vuelve a leer el QR. El LEFT JOIN conserva los ingresos.
     */
    @Query("""
            select e from EventoAcceso e left join e.motivo m
            where e.codigoQr = :qr and (m is null or m.id = 6)
            """)
    Optional<EventoAcceso> decision(CodigoQr qr);

    /**
     * "Mis accesos": ingresos y denegaciones con los QR de la cuenta, del más reciente
     * al más antiguo. Trae portero y motivo en la misma consulta (el motivo puede faltar: ingreso).
     */
    @Query("""
            select e from EventoAcceso e join fetch e.portero left join fetch e.motivo
            where e.codigoQr.usuario = :usuario
            order by e.registradoEn desc
            """)
    List<EventoAcceso> deUsuario(Usuario usuario, Limit limite);
}
