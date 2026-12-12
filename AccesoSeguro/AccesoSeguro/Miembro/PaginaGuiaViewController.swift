import UIKit

/// Una página de la guía inicial: ícono, título, texto y el botón Saltar o Empezar.
/// La misma escena del storyboard se usa para las 3 páginas con distinto contenido.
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

    /// Se llama antes de mostrar la página (las vistas aún no existen).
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
        // En la última página el botón invita a empezar; en las demás permite saltar la guía.
        var configuracion: UIButton.Configuration = esUltima ? .filled() : .plain()
        configuracion.title = esUltima ? "Empezar" : "Saltar"
        btnAccion.configuration = configuracion
    }

    @IBAction func tocarAccion(_ sender: UIButton) {
        alTocar?()
    }
}
