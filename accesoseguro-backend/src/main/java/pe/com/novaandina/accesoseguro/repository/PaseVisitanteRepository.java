package pe.com.novaandina.accesoseguro.repository;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;

import jakarta.persistence.LockModeType;
import pe.com.novaandina.accesoseguro.entity.PaseVisitante;
import pe.com.novaandina.accesoseguro.entity.Usuario;

public interface PaseVisitanteRepository extends JpaRepository<PaseVisitante, Integer> {
    @Query("""
            select p from PaseVisitante p join fetch p.estado join fetch p.tipoDocumento
            where p.registradoPor = :invitante
            order by p.fechaVisita desc, p.id desc
            """)
    List<PaseVisitante> deInvitante(Usuario invitante);

    @Query("""
            select p from PaseVisitante p join fetch p.estado e join fetch p.tipoDocumento
            join fetch p.registradoPor r join fetch r.rol
            order by e.id, p.fechaVisita desc, p.id desc
            """)
    List<PaseVisitante> paraPortal();

    @Query("""
            select count(p) from PaseVisitante p
            where p.registradoPor = :invitante and p.fechaVisita = :fecha
              and p.estado.id in (1, 2)
            """)
    long vigentesDelDia(Usuario invitante, LocalDate fecha);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select p from PaseVisitante p where p.id = :id")
    Optional<PaseVisitante> buscarParaActualizar(Integer id);

    @Query("select count(p) from PaseVisitante p where p.estado.id = 1")
    long pendientes();
}
