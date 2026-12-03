package pe.com.novaandina.accesoseguro.repository;

import java.util.Optional;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;

import jakarta.persistence.LockModeType;
import pe.com.novaandina.accesoseguro.entity.CodigoQr;

public interface CodigoQrRepository extends JpaRepository<CodigoQr, Long> {

    /**
     * Busca el QR y bloquea su fila hasta el fin de la transacción (SELECT ... FOR UPDATE).
     * Si dos porteros leen el mismo QR a la vez, el segundo espera y ve el estado ya cambiado.
     */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select q from CodigoQr q where q.token = :token")
    Optional<CodigoQr> buscarParaActualizar(String token);
}
