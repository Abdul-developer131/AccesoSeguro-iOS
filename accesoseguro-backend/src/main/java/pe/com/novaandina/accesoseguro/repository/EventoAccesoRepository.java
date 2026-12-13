package pe.com.novaandina.accesoseguro.repository;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import org.springframework.data.domain.Limit;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

import pe.com.novaandina.accesoseguro.entity.CodigoQr;
import pe.com.novaandina.accesoseguro.entity.EventoAcceso;
import pe.com.novaandina.accesoseguro.entity.Usuario;

public interface EventoAccesoRepository extends JpaRepository<EventoAcceso, Long> {
    @Query("select max(e.registradoEn) from EventoAcceso e where e.codigoQr.usuario = :usuario and e.motivo is null")
    Optional<LocalDateTime> ultimoIngreso(Usuario usuario);

    @Query("""
            select max(e.registradoEn) from EventoAcceso e
            where e.codigoQr.usuario = :usuario and e.motivo.id = 6 and e.registradoEn >= :desde
            """)
    Optional<LocalDateTime> ultimaSuplantacion(Usuario usuario, LocalDateTime desde);

    @Query("""
            select e from EventoAcceso e left join e.motivo m
            where e.codigoQr = :qr and (m is null or m.id = 6)
            """)
    // Ingreso o suplantación del QR; ignora las denegaciones automáticas posteriores.
    Optional<EventoAcceso> decision(CodigoQr qr);

    @Query("""
            select e from EventoAcceso e join fetch e.portero left join fetch e.motivo
            where e.codigoQr.usuario = :usuario
            order by e.registradoEn desc
            """)
    List<EventoAcceso> deUsuario(Usuario usuario, Limit limite);

    @Query("""
            select e from EventoAcceso e
            left join fetch e.codigoQr q left join fetch q.usuario u left join fetch u.rol
            left join fetch q.pase p left join fetch p.tipoDocumento
            left join fetch e.motivo
            where e.portero = :portero and e.registradoEn >= :desde and e.registradoEn < :hasta
            order by e.registradoEn desc
            """)
    List<EventoAcceso> delPortero(Usuario portero, LocalDateTime desde, LocalDateTime hasta);

    @Query(value = """
            select e from EventoAcceso e
            join fetch e.portero po
            left join fetch e.codigoQr q left join fetch q.usuario u left join fetch u.rol
            left join fetch q.pase p left join fetch p.tipoDocumento
            left join fetch e.motivo m
            where e.registradoEn >= :desde and e.registradoEn < :hasta
              and (:ingreso is null or (:ingreso = true and m is null) or (:ingreso = false and m is not null))
              and (:motivoId is null or m.id = :motivoId)
              and (:porteroId is null or po.id = :porteroId)
              and (:texto is null
                   or lower(concat(u.nombres, ' ', u.apellidos)) like :texto
                   or lower(u.codigoInstitucional) like :texto
                   or lower(u.numeroDocumento) like :texto
                   or lower(concat(p.nombres, ' ', p.apellidos)) like :texto
                   or lower(p.numeroDocumento) like :texto)
            order by e.registradoEn desc
            """, countQuery = """
            select count(e) from EventoAcceso e
            join e.portero po
            left join e.codigoQr q left join q.usuario u
            left join q.pase p
            left join e.motivo m
            where e.registradoEn >= :desde and e.registradoEn < :hasta
              and (:ingreso is null or (:ingreso = true and m is null) or (:ingreso = false and m is not null))
              and (:motivoId is null or m.id = :motivoId)
              and (:porteroId is null or po.id = :porteroId)
              and (:texto is null
                   or lower(concat(u.nombres, ' ', u.apellidos)) like :texto
                   or lower(u.codigoInstitucional) like :texto
                   or lower(u.numeroDocumento) like :texto
                   or lower(concat(p.nombres, ' ', p.apellidos)) like :texto
                   or lower(p.numeroDocumento) like :texto)
            """)
    Page<EventoAcceso> bitacora(LocalDateTime desde, LocalDateTime hasta, Boolean ingreso, Short motivoId,
            Integer porteroId, String texto, Pageable pagina);

    @Query("""
            select e from EventoAcceso e
            join fetch e.portero
            left join fetch e.codigoQr q left join fetch q.usuario u left join fetch u.rol
            left join fetch q.pase p left join fetch p.tipoDocumento
            join fetch e.motivo m
            where m.id in (1, 6) and e.registradoEn >= :desde
            order by e.registradoEn desc
            """)
    List<EventoAcceso> alertas(LocalDateTime desde, Limit limite);

    @Query("""
            select e.registradoEn, m.id from EventoAcceso e left join e.motivo m
            where e.registradoEn >= :desde and e.registradoEn < :hasta
            """)
    List<Object[]> resumen(LocalDateTime desde, LocalDateTime hasta);

    @Query("""
            select e.validadoEn, e.registradoEn from EventoAcceso e left join e.motivo m
            where e.codigoQr is not null and (m is null or m.id = 6)
              and e.registradoEn >= :desde and e.registradoEn < :hasta
            """)
    List<Object[]> decididos(LocalDateTime desde, LocalDateTime hasta);
}
