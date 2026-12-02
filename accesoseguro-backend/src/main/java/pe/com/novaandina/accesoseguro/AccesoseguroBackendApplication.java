package pe.com.novaandina.accesoseguro;

import java.util.TimeZone;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
public class AccesoseguroBackendApplication {

	public static void main(String[] args) {
		// Zona por defecto de la JVM en UTC (sección 9.5). Hibernate convierte cada
		// LocalDateTime a java.sql.Timestamp con la zona por defecto, y el driver de
		// MySQL guarda ese instante en la zona de la conexión (UTC). Si la JVM usara
		// la zona del sistema (Lima), cada hora se guardaría con 5 horas de más.
		// Fijarla aquí hace que el resultado no dependa de la máquina donde corra.
		TimeZone.setDefault(TimeZone.getTimeZone("UTC"));
		SpringApplication.run(AccesoseguroBackendApplication.class, args);
	}

}
