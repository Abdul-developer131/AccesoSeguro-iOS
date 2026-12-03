package pe.com.novaandina.accesoseguro.repository;

import org.springframework.data.jpa.repository.JpaRepository;

import pe.com.novaandina.accesoseguro.entity.MotivoDenegacion;

public interface MotivoDenegacionRepository extends JpaRepository<MotivoDenegacion, Short> {
}
