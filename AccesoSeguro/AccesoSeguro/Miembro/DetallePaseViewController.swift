import UIKit

/// QR de un pase aprobado (escena en Main.storyboard, sección 6.5). El invitante
/// lo comparte con su visitante desde el menú de iOS (UIActivityViewController).
final class DetallePaseViewController: UIViewController {

    @IBOutlet weak var lblNombre: UILabel!
    @IBOutlet weak var lblDocumento: UILabel!
    @IBOutlet weak var lblFecha: UILabel!
    @IBOutlet weak var imgQR: UIImageView!
    @IBOutlet weak var lblEstado: UILabel!
    @IBOutlet weak var btnCompartir: UIButton!

    /// Lo entrega "Mis invitaciones" en prepare(for:sender:). Siempre un pase aprobado.
    var pase: Pase?

    override func viewDidLoad() {
        super.viewDidLoad()
        guard let pase, let qr = pase.qr else { return }
        lblNombre.text = pase.nombreCompleto
        lblDocumento.text = "\(nombreTipoDocumento(pase.tipoDocumento)) \(pase.numeroDocumento)"
        lblFecha.text = "Visita: \(pase.fechaVisitaParaMostrar)"
        imgQR.image = GeneradorQR.imagen(texto: qr.token, escala: 20)
        if qr.usado {
            // Un solo uso: ya no sirve para entrar.
            imgQR.alpha = 0.25
            lblEstado.text = "Este pase ya se usó para ingresar."
            btnCompartir.isEnabled = false
        } else {
            lblEstado.text = "Vale solo el \(pase.fechaVisitaParaMostrar), una sola vez. El visitante debe presentar su documento en la puerta."
        }
    }

    @IBAction func compartir(_ sender: UIButton) {
        guard let pase, let imagen = imagenParaCompartir(pase) else { return }
        // "Guardar imagen" del menú requiere NSPhotoLibraryAddUsageDescription (Info.plist).
        let menu = UIActivityViewController(activityItems: [imagen], applicationActivities: nil)
        menu.popoverPresentationController?.sourceView = sender
        present(menu, animated: true)
    }

    /// QR con un margen blanco y los datos del pase debajo, para que el visitante
    /// sepa para quién y para qué día es. Se genera en memoria al compartir.
    private func imagenParaCompartir(_ pase: Pase) -> UIImage? {
        guard let qr = pase.qr, let codigo = GeneradorQR.imagen(texto: qr.token, escala: 20) else { return nil }
        let ancho: CGFloat = 600
        let margen: CGFloat = 40
        let ladoQR = ancho - 2 * margen
        let lineas = [
            "Pase de visitante · AccesoSeguro",
            pase.nombreCompleto,
            "\(nombreTipoDocumento(pase.tipoDocumento)) \(pase.numeroDocumento)",
            "Vale solo el \(pase.fechaVisitaParaMostrar), una sola vez",
        ]
        let alto = margen + ladoQR + 20 + CGFloat(lineas.count) * 34 + margen

        let formato = UIGraphicsImageRendererFormat()
        formato.scale = 1
        let lienzo = UIGraphicsImageRenderer(size: CGSize(width: ancho, height: alto), format: formato)
        return lienzo.image { contexto in
            UIColor.white.setFill()
            contexto.fill(CGRect(x: 0, y: 0, width: ancho, height: alto))
            // Sin interpolación: los módulos del QR se mantienen nítidos al escalar.
            contexto.cgContext.interpolationQuality = .none
            codigo.draw(in: CGRect(x: margen, y: margen, width: ladoQR, height: ladoQR))

            let parrafo = NSMutableParagraphStyle()
            parrafo.alignment = .center
            var y = margen + ladoQR + 20
            for (i, linea) in lineas.enumerated() {
                let atributos: [NSAttributedString.Key: Any] = [
                    .font: i == 1 ? UIFont.boldSystemFont(ofSize: 26) : UIFont.systemFont(ofSize: 22),
                    .foregroundColor: UIColor.black,
                    .paragraphStyle: parrafo,
                ]
                (linea as NSString).draw(in: CGRect(x: margen, y: y, width: ladoQR, height: 34), withAttributes: atributos)
                y += 34
            }
        }
    }
}
