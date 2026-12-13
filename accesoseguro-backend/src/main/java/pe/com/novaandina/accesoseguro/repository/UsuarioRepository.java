package pe.com.novaandina.accesoseguro.repository;

import java.util.List;
import java.util.Optional;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;

import jakarta.persistence.LockModeType;

import pe.com.novaandina.accesoseguro.entity.Usuario;

public interface UsuarioRepository extends JpaRepository<Usuario, Integer> {
    @EntityGraph(attributePaths = {"rol", "estado"})
    Optional<Usuario> findByFirebaseUid(String firebaseUid);

    // Bloquea al invitante para que dos solicitudes simultáneas no pasen el límite diario.
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select u from Usuario u where u.id = :id")
    Optional<Usuario> bloquear(Integer id);

    @Query("select u from Usuario u where u.rol.id = 4 order by u.nombres, u.apellidos")
    List<Usuario> porteros();

    @Query("select count(u) from Usuario u where u.primerIngresoEn is null and u.estado.id = 1 and u.rol.id <> 5")
    long sinPrimerIngreso();

    @Query(value = """
            select u from Usuario u join fetch u.rol r join fetch u.estado es join fetch u.tipoDocumento
            where (:rolId is null or r.id = :rolId)
              and (:estadoId is null or es.id = :estadoId)
              and (:texto is null
                   or lower(concat(u.nombres, ' ', u.apellidos)) like :texto
                   or lower(u.correo) like :texto
                   or lower(u.codigoInstitucional) like :texto
                   or lower(u.numeroDocumento) like :texto)
            order by u.apellidos, u.nombres
            """, countQuery = """
            select count(u) from Usuario u join u.rol r join u.estado es
            where (:rolId is null or r.id = :rolId)
              and (:estadoId is null or es.id = :estadoId)
              and (:texto is null
                   or lower(concat(u.nombres, ' ', u.apellidos)) like :texto
                   or lower(u.correo) like :texto
                   or lower(u.codigoInstitucional) like :texto
                   or lower(u.numeroDocumento) like :texto)
            """)
    Page<Usuario> buscar(Short rolId, Short estadoId, String texto, Pageable pagina);
}
