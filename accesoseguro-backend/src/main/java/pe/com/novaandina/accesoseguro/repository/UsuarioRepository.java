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

    /** Busca la cuenta por el uid del token; trae rol y estado en la misma consulta. */
    @EntityGraph(attributePaths = {"rol", "estado"})
    Optional<Usuario> findByFirebaseUid(String firebaseUid);

    /**
     * Bloquea la fila del usuario hasta el fin de la transacción (SELECT ... FOR UPDATE).
     * Serializa las solicitudes de pases de un mismo invitante para que dos pedidos
     * simultáneos no superen el límite diario (regla 6.5.4).
     */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select u from Usuario u where u.id = :id")
    Optional<Usuario> bloquear(Integer id);

    /** Porteros (rol seguridad) para el filtro de la bitácora. */
    @Query("select u from Usuario u where u.rol.id = 4 order by u.nombres, u.apellidos")
    List<Usuario> porteros();

    /**
     * Panel: cuentas activas de la app que aún no iniciaron sesión ninguna vez (regla 6.1.3).
     * Sin administradores: usan el portal, que no registra primer_ingreso_en.
     */
    @Query("select count(u) from Usuario u where u.primerIngresoEn is null and u.estado.id = 1 and u.rol.id <> 5")
    long sinPrimerIngreso();

    /**
     * Usuarios del portal: búsqueda por nombre, correo, código o documento ({@code texto} ya en
     * minúsculas y con %), con filtros de rol y estado (nulo = sin filtro).
     */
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
