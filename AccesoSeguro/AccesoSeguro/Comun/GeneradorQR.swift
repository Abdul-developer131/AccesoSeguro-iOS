import UIKit
import CoreImage

/// Dibuja un QR a partir de un texto con Core Image (sección 8.4). Lo usan el
/// carnet del miembro y el pase de visitante. La imagen vive solo en memoria (sección 8.2).
enum GeneradorQR {

    /// - Parameter escala: cada módulo del QR mide `escala` píxeles; se escala sin
    ///   interpolación para que los bordes queden nítidos.
    static func imagen(texto: String, escala: CGFloat = 10) -> UIImage? {
        guard let filtro = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        filtro.setValue(Data(texto.utf8), forKey: "inputMessage")
        // Nivel M: recupera hasta ~15 % de daño; suficiente para una pantalla.
        filtro.setValue("M", forKey: "inputCorrectionLevel")
        guard let qr = filtro.outputImage else { return nil }

        let escalado = qr.transformed(by: CGAffineTransform(scaleX: escala, y: escala))
        guard let cgImage = CIContext().createCGImage(escalado, from: escalado.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
