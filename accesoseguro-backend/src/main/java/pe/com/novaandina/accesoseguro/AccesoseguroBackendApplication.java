package pe.com.novaandina.accesoseguro;

import java.util.TimeZone;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
public class AccesoseguroBackendApplication {
	public static void main(String[] args) {
		// La JVM trabaja en UTC; la hora de Lima solo se usa para mostrar y para la vigencia.
		TimeZone.setDefault(TimeZone.getTimeZone("UTC"));
		SpringApplication.run(AccesoseguroBackendApplication.class, args);
	}
}
