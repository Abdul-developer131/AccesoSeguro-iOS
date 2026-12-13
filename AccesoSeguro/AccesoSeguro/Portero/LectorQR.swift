import UIKit
import Vision
import CoreImage

enum LectorQR {
    static func leer(de imagen: UIImage) -> String? {
        guard let cgImage = imagen.cgImage else {
            print("LectorQR: la imagen no tiene CGImage")
            return nil
        }

        if let texto = leerConVision(cgImage) {
            print("LectorQR: leído con Vision")
            return texto
        }

        // En el simulador Vision falla; Core Image es el respaldo.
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
