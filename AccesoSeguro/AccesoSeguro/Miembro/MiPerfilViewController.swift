import UIKit

/// "Mi perfil" (sección 8.1): los datos del perfil guardado en Core Data (abre al instante
/// y también sin conexión) y la foto que ve el portero al validar el QR.
/// La foto se pide a la API y vive solo en memoria: no se guarda en Core Data (sección 8.2).
final class MiPerfilViewController: UIViewController {

    @IBOutlet weak var imgFoto: UIImageView!
    @IBOutlet weak var lblNombre: UILabel!
    @IBOutlet weak var lblRol: UILabel!
    @IBOutlet weak var lblCorreo: UILabel!
    @IBOutlet weak var lblVigencia: UILabel!
    @IBOutlet weak var lblNota: UILabel!
    @IBOutlet weak var lblEstadoFoto: UILabel!

    override func viewDidLoad() {
        super.viewDidLoad()
        imgFoto.layer.cornerRadius = 16
        imgFoto.clipsToBounds = true
        mostrarDatos()
        Task { await cargarFoto() }
    }

    /// Vuelve a abrir la guía inicial (también sirve para mostrarla en la exposición).
    @IBAction func verGuia(_ sender: Any) {
        GuiaViewController.presentar(desde: self)
    }

    private func mostrarDatos() {
        guard let perfil = Persistencia.perfilGuardado() else {
            lblNombre.text = "Perfil no disponible"
            [lblRol, lblCorreo, lblVigencia].forEach { $0?.text = nil }
            return
        }
        lblNombre.text = perfil.nombreCompleto
        let codigo = perfil.codigoInstitucional.map { " · \($0)" } ?? ""
        lblRol.text = "\(perfil.rol.capitalized)\(codigo)"
        lblCorreo.text = perfil.correo
        lblVigencia.text = "Vigente hasta \(perfil.vigenciaParaMostrar)"
    }

    private func cargarFoto() async {
        mostrarSinFoto(mensaje: "Cargando foto...", esError: false)
        do {
            let datos = try await APIClient.shared.miFoto()
            guard let foto = UIImage(data: datos) else {
                mostrarSinFoto(mensaje: "No se pudo mostrar tu foto.", esError: true)
                return
            }
            imgFoto.contentMode = .scaleAspectFill
            imgFoto.image = foto
            lblEstadoFoto.isHidden = true
        } catch APIError.sinConexion {
            mostrarSinFoto(mensaje: "Sin conexión: tu foto no está disponible. Los datos son los últimos guardados.",
                           esError: true)
        } catch APIError.servidor(_, let codigo, let mensaje) {
            mostrarSinFoto(mensaje: codigo == "FOTO_NO_DISPONIBLE"
                           ? "No se pudo cargar tu foto. Si el problema sigue, acércate a administración."
                           : mensaje,
                           esError: true)
        } catch {
            mostrarSinFoto(mensaje: error.localizedDescription, esError: true)
        }
    }

    private func mostrarSinFoto(mensaje: String, esError: Bool) {
        imgFoto.contentMode = .scaleAspectFit
        imgFoto.tintColor = .tertiaryLabel
        imgFoto.image = UIImage(systemName: "person.crop.square")
        lblEstadoFoto.text = mensaje
        lblEstadoFoto.textColor = esError ? .systemRed : .secondaryLabel
        lblEstadoFoto.isHidden = false
    }
}
