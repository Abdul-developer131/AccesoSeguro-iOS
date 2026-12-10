package pe.com.novaandina.accesoseguro.exception;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;

import pe.com.novaandina.accesoseguro.dto.ErrorRespuesta;

/**
 * Convierte las excepciones de la API en respuestas JSON con un formato único.
 * Solo para los @RestController: el portal (Thymeleaf) muestra sus errores en la página.
 */
@RestControllerAdvice(annotations = RestController.class)
public class ManejadorErrores {

    private static final Logger log = LoggerFactory.getLogger(ManejadorErrores.class);

    @ExceptionHandler(AccesoDenegadoException.class)
    @ResponseStatus(HttpStatus.FORBIDDEN)
    ErrorRespuesta accesoDenegado(AccesoDenegadoException ex) {
        return new ErrorRespuesta(ex.getMotivo().name(), ex.getMotivo().getMensaje());
    }

    @ExceptionHandler(ConflictoException.class)
    @ResponseStatus(HttpStatus.CONFLICT)
    ErrorRespuesta conflicto(ConflictoException ex) {
        return new ErrorRespuesta(ex.getConflicto().name(), ex.getConflicto().getMensaje());
    }

    /** Una regla de negocio rechaza un dato de la solicitud (p. ej. la fecha de un pase). */
    @ExceptionHandler(SolicitudInvalidaException.class)
    @ResponseStatus(HttpStatus.BAD_REQUEST)
    ErrorRespuesta datoInvalido(SolicitudInvalidaException ex) {
        return new ErrorRespuesta(ex.getDato().name(), ex.getDato().getMensaje());
    }

    /** Cuerpo ausente, JSON mal formado, campos obligatorios vacíos o un id que no es número. */
    @ExceptionHandler({ MethodArgumentNotValidException.class, HttpMessageNotReadableException.class,
            MethodArgumentTypeMismatchException.class })
    @ResponseStatus(HttpStatus.BAD_REQUEST)
    ErrorRespuesta solicitudInvalida(Exception ex) {
        return new ErrorRespuesta("SOLICITUD_INVALIDA", "La solicitud no tiene el formato esperado.");
    }

    @ExceptionHandler(FotoNoDisponibleException.class)
    @ResponseStatus(HttpStatus.INTERNAL_SERVER_ERROR)
    ErrorRespuesta fotoNoDisponible(FotoNoDisponibleException ex) {
        log.error(ex.getMessage(), ex.getCause());
        return new ErrorRespuesta("FOTO_NO_DISPONIBLE", "No se pudo cargar la foto del titular. Intenta de nuevo.");
    }
}
