package pe.com.novaandina.accesoseguro.repository;

import org.springframework.data.jpa.repository.JpaRepository;

import pe.com.novaandina.accesoseguro.entity.EstadoQr;

public interface EstadoQrRepository extends JpaRepository<EstadoQr, Short> {
}
