package pe.com.novaandina.accesoseguro.repository;

import org.springframework.data.jpa.repository.JpaRepository;

import pe.com.novaandina.accesoseguro.entity.CodigoQr;

public interface CodigoQrRepository extends JpaRepository<CodigoQr, Long> {
}
