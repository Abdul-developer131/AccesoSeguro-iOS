package pe.com.novaandina.accesoseguro.service;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.regex.Pattern;

import pe.com.novaandina.accesoseguro.config.TiempoConfig;
import pe.com.novaandina.accesoseguro.entity.TipoDocumento;
import pe.com.novaandina.accesoseguro.exception.DatoInvalido;
import pe.com.novaandina.accesoseguro.exception.SolicitudInvalidaException;

final class ReglasPase {
    static final int DIAS_DE_ANTICIPACION = 30;

    private static final short DNI = 1;
    private static final Pattern FORMATO_DNI = Pattern.compile("\\d{8}");
    private static final Pattern FORMATO_OTRO = Pattern.compile("[A-Z0-9]{6,12}");

    private ReglasPase() {
    }

    static String documento(TipoDocumento tipo, String numero) {
        String documento = numero.strip().toUpperCase();
        Pattern formato = tipo.getId() == DNI ? FORMATO_DNI : FORMATO_OTRO;
        if (!formato.matcher(documento).matches()) {
            throw new SolicitudInvalidaException(DatoInvalido.DOCUMENTO_INVALIDO);
        }
        return documento;
    }

    static void validarFecha(LocalDate fecha, LocalDate hoyEnLima) {
        if (fecha.isBefore(hoyEnLima) || fecha.isAfter(hoyEnLima.plusDays(DIAS_DE_ANTICIPACION))) {
            throw new SolicitudInvalidaException(DatoInvalido.FECHA_VISITA_INVALIDA);
        }
    }

    // El QR del pase vence a las 00:00 del día siguiente en Lima, expresado en UTC.
    static LocalDateTime finDelDia(LocalDate fechaVisita) {
        return fechaVisita.plusDays(1).atStartOfDay(TiempoConfig.ZONA_LIMA)
                .withZoneSameInstant(ZoneOffset.UTC).toLocalDateTime();
    }

    static String limpiar(String texto) {
        return texto.strip().replaceAll("\\s+", " ");
    }
}
