package pe.com.novaandina.accesoseguro.service;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Base64;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import pe.com.novaandina.accesoseguro.exception.FotoNoDisponibleException;

/**
 * Lee las fotos guardadas en disco (sección 7: en MySQL solo va la ruta).
 * {@code foto_ruta} es relativa a {@code accesoseguro.fotos.raiz}; la miniatura
 * tiene la misma ruta con el sufijo _min (fotos/ana.jpg -> fotos/ana_min.jpg).
 */
@Service
public class FotoService {

    private final Path raiz;

    public FotoService(@Value("${accesoseguro.fotos.raiz}") String raiz) {
        this.raiz = Path.of(raiz).toAbsolutePath().normalize();
    }

    /** Miniatura en Base64 para enviarla dentro del JSON (regla 6.3.2). */
    public String miniaturaEnBase64(String fotoRuta) {
        return Base64.getEncoder().encodeToString(miniatura(fotoRuta));
    }

    /** Bytes JPEG de la miniatura: los usan validar (en Base64) y Mi perfil (tal cual). */
    public byte[] miniatura(String fotoRuta) {
        Path archivo = raiz.resolve(rutaMiniatura(fotoRuta)).normalize();
        // Evita que una ruta con ".." lea archivos fuera de la carpeta de fotos.
        if (!archivo.startsWith(raiz)) {
            throw new FotoNoDisponibleException(fotoRuta, null);
        }
        try {
            return Files.readAllBytes(archivo);
        } catch (IOException e) {
            throw new FotoNoDisponibleException(archivo.toString(), e);
        }
    }

    static String rutaMiniatura(String fotoRuta) {
        int punto = fotoRuta.lastIndexOf('.');
        int barra = fotoRuta.lastIndexOf('/');
        if (punto <= barra) {
            return fotoRuta + "_min";
        }
        return fotoRuta.substring(0, punto) + "_min" + fotoRuta.substring(punto);
    }
}
