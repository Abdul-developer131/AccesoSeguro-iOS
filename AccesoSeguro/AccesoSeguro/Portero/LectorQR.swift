import UIKit
import Vision
import CoreImage

/// Lee el texto de un código QR en una imagen (sección 8.4).
/// Solo extrae el contenido; si el QR es válido lo decide el servidor.
///
/// La herramienta principal es Vision. En el simulador, Vision no puede crear su
/// motor de inferencia ("Could not create inference context") y no detecta nada;
/// por eso, como respaldo, se usa el detector de QR de Core Image. En un iPhone
/// lee Vision. La consola de Xcode indica qué camino funcionó.
enum LectorQR {

    /// Devuelve el texto del primer QR encontrado, o nil si la imagen no tiene ninguno.
    static func leer(de imagen: UIImage) -> String? {
        guard let cgImage = imagen.cgImage else {
            print("LectorQR: la imagen no tiene CGImage")
            return nil
        }

        if let texto = leerConVision(cgImage) {
            print("LectorQR: leído con Vision")
            return texto
        }

        if let texto = leerConCoreImage(cgImage) {
            print("LectorQR: leído con Core Image (respaldo)")
            return texto
        }

        print("LectorQR: no se encontró ningún QR")
        return nil
    }

    private static func leerConVision(_ cgImage: CGImage) -> String? {
        let solicitud = VNDetectBarcodesRequest()
        solicitud.symbologies = [.qr]

        let manejador = VNImageRequestHandler(cgImage: cgImage, options: [:])
        do {
            try manejador.perform([solicitud])
        } catch {
            print("LectorQR: Vision falló: \(error)")
            return nil
        }
        return solicitud.results?.compactMap(\.payloadStringValue).first
    }

    private static func leerConCoreImage(_ cgImage: CGImage) -> String? {
        let detector = CIDetector(ofType: CIDetectorTypeQRCode, context: nil,
                                  options: [CIDetectorAccuracy: CIDetectorAccuracyHigh])
        let rasgos = detector?.features(in: CIImage(cgImage: cgImage)) ?? []
        return rasgos.compactMap { ($0 as? CIQRCodeFeature)?.messageString }.first
    }
}
