package pe.com.novaandina.accesoseguro.repository;

import java.util.Collection;
import java.util.List;
import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;

import jakarta.persistence.LockModeType;
import pe.com.novaandina.accesoseguro.entity.CodigoQr;
import pe.com.novaandina.accesoseguro.entity.PaseVisitante;

public interface CodigoQrRepository extends JpaRepository<CodigoQr, Long> {
    // SELECT ... FOR UPDATE: dos porteros no pueden validar el mismo QR a la vez.
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select q from CodigoQr q where q.token = :token")
    Optional<CodigoQr> buscarParaActualizar(String token);

    @Query("select q from CodigoQr q join fetch q.estado where q.pase.id = :paseId")
    Optional<CodigoQr> dePase(Integer paseId);

    @Query("select q from CodigoQr q join fetch q.estado where q.pase in :pases")
    List<CodigoQr> deLosPases(Collection<PaseVisitante> pases);
}
