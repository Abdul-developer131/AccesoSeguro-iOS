import UIKit
import CoreImage

enum GeneradorQR {
    static func imagen(texto: String, escala: CGFloat = 10) -> UIImage? {
        guard let filtro = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        filtro.setValue(Data(texto.utf8), forKey: "inputMessage")
        filtro.setValue("M", forKey: "inputCorrectionLevel")
        guard let qr = filtro.outputImage else { return nil }

        let escalado = qr.transformed(by: CGAffineTransform(scaleX: escala, y: escala))
        guard let cgImage = CIContext().createCGImage(escalado, from: escalado.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
