import UIKit

final class PaginaGuiaViewController: UIViewController {
    @IBOutlet weak var imgIcono: UIImageView!
    @IBOutlet weak var lblTitulo: UILabel!
    @IBOutlet weak var lblTexto: UILabel!
    @IBOutlet weak var btnAccion: UIButton!

    private var icono = ""
    private var titulo = ""
    private var texto = ""
    private var esUltima = false
    private var alTocar: (() -> Void)?

    func configurar(icono: String, titulo: String, texto: String, esUltima: Bool,
                    alTocar: @escaping () -> Void) {
        self.icono = icono
        self.titulo = titulo
        self.texto = texto
        self.esUltima = esUltima
        self.alTocar = alTocar
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        imgIcono.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: 90, weight: .regular)
        imgIcono.image = UIImage(systemName: icono)
        lblTitulo.text = titulo
        lblTexto.text = texto
        var configuracion: UIButton.Configuration = esUltima ? .filled() : .plain()
        configuracion.title = esUltima ? "Empezar" : "Saltar"
        btnAccion.configuration = configuracion
    }

    @IBAction func tocarAccion(_ sender: UIButton) {
        alTocar?()
    }
}
