package pe.com.novaandina.accesoseguro.exception;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestControllerAdvice;

import pe.com.novaandina.accesoseguro.dto.ErrorRespuesta;

/** Convierte las excepciones de la API en respuestas JSON con un formato único. */
@RestControllerAdvice
public class ManejadorErrores {

    @ExceptionHandler(AccesoDenegadoException.class)
    @ResponseStatus(HttpStatus.FORBIDDEN)
    ErrorRespuesta accesoDenegado(AccesoDenegadoException ex) {
        return new ErrorRespuesta(ex.getMotivo().name(), ex.getMotivo().getMensaje());
    }
}
