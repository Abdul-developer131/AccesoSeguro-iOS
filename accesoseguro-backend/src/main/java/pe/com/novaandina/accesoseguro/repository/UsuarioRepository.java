package pe.com.novaandina.accesoseguro.repository;

import java.util.Optional;

import org.springframework.data.jpa.repository.EntityGraph;
import org.springframework.data.jpa.repository.JpaRepository;

import pe.com.novaandina.accesoseguro.entity.Usuario;

public interface UsuarioRepository extends JpaRepository<Usuario, Integer> {

    /** Busca la cuenta por el uid del token; trae rol y estado en la misma consulta. */
    @EntityGraph(attributePaths = {"rol", "estado"})
    Optional<Usuario> findByFirebaseUid(String firebaseUid);
}
