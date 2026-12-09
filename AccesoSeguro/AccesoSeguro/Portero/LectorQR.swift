import UIKit
import Vision
import CoreImage

/// Lee el texto de un código QR en una imagen (sección 8.4).
/// Solo extrae el contenido; si el QR es válido lo decide el servidor.
///
/// La herramienta principal es Vision. En el simulador, Vision a veces no puede
/// crear su motor de aprendizaje automático y no detecta nada; por eso se reintenta
/// con Vision solo en CPU y, como último respaldo, con el detector de Core Image.
/// La consola de Xcode indica qué camino funcionó.
enum LectorQR {

    /// Devuelve el texto del primer QR encontrado, o nil si la imagen no tiene ninguno.
    static func leer(de imagen: UIImage) -> String? {
        guard let cgImage = imagen.cgImage else {
            print("LectorQR: la imagen no tiene CGImage")
            return nil
        }

        if let texto = leerConVision(cgImage, soloCPU: false) {
            print("LectorQR: leído con Vision")
            return texto
        }

        #if targetEnvironment(simulator)
        if let texto = leerConVision(cgImage, soloCPU: true) {
            print("LectorQR: leído con Vision (solo CPU, simulador)")
            return texto
        }
        #endif

        if let texto = leerConCoreImage(cgImage) {
            print("LectorQR: leído con Core Image (respaldo)")
            return texto
        }

        print("LectorQR: no se encontró ningún QR")
        return nil
    }

    private static func leerConVision(_ cgImage: CGImage, soloCPU: Bool) -> String? {
        let solicitud = VNDetectBarcodesRequest()
        solicitud.symbologies = [.qr]
        if soloCPU {
            solicitud.usesCPUOnly = true
        }

        let manejador = VNImageRequestHandler(cgImage: cgImage, options: [:])
        do {
            try manejador.perform([solicitud])
        } catch {
            print("LectorQR: Vision\(soloCPU ? " (solo CPU)" : "") falló: \(error)")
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
