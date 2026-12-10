package pe.com.novaandina.accesoseguro.service;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.regex.Pattern;

import pe.com.novaandina.accesoseguro.config.TiempoConfig;
import pe.com.novaandina.accesoseguro.entity.TipoDocumento;
import pe.com.novaandina.accesoseguro.exception.DatoInvalido;
import pe.com.novaandina.accesoseguro.exception.SolicitudInvalidaException;

/**
 * Reglas de los datos de un pase de visitante (sección 6.5), comunes a la
 * invitación de un miembro (API) y al pase de un externo (portal).
 */
final class ReglasPase {

    /** Hasta cuántos días adelante se puede registrar una visita. */
    static final int DIAS_DE_ANTICIPACION = 30;

    private static final short DNI = 1;
    private static final Pattern FORMATO_DNI = Pattern.compile("\\d{8}");
    /** Carné de extranjería o pasaporte. */
    private static final Pattern FORMATO_OTRO = Pattern.compile("[A-Z0-9]{6,12}");

    private ReglasPase() {
    }

    /** Devuelve el número normalizado (sin espacios y en mayúsculas) o lanza DOCUMENTO_INVALIDO. */
    static String documento(TipoDocumento tipo, String numero) {
        String documento = numero.strip().toUpperCase();
        Pattern formato = tipo.getId() == DNI ? FORMATO_DNI : FORMATO_OTRO;
        if (!formato.matcher(documento).matches()) {
            throw new SolicitudInvalidaException(DatoInvalido.DOCUMENTO_INVALIDO);
        }
        return documento;
    }

    /** La visita va desde hoy (en Lima) hasta DIAS_DE_ANTICIPACION días adelante. */
    static void validarFecha(LocalDate fecha, LocalDate hoyEnLima) {
        if (fecha.isBefore(hoyEnLima) || fecha.isAfter(hoyEnLima.plusDays(DIAS_DE_ANTICIPACION))) {
            throw new SolicitudInvalidaException(DatoInvalido.FECHA_VISITA_INVALIDA);
        }
    }

    /** Fin del día de la visita en Lima (00:00 del día siguiente), expresado en UTC: vence el QR del pase. */
    static LocalDateTime finDelDia(LocalDate fechaVisita) {
        return fechaVisita.plusDays(1).atStartOfDay(TiempoConfig.ZONA_LIMA)
                .withZoneSameInstant(ZoneOffset.UTC).toLocalDateTime();
    }

    /** Quita espacios al inicio y al final, y deja uno solo entre palabras. */
    static String limpiar(String texto) {
        return texto.strip().replaceAll("\\s+", " ");
    }
}
