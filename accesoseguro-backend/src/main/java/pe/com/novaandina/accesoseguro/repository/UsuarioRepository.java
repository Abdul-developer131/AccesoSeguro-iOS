package pe.com.novaandina.accesoseguro.repository;

import java.util.Optional;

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
}
