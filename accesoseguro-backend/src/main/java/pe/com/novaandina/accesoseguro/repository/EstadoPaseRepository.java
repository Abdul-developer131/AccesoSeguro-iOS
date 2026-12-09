package pe.com.novaandina.accesoseguro.repository;

import org.springframework.data.jpa.repository.JpaRepository;

import pe.com.novaandina.accesoseguro.entity.EstadoPase;

public interface EstadoPaseRepository extends JpaRepository<EstadoPase, Short> {
}
