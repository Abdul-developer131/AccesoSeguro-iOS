import UIKit
import FirebaseAuth

/// Pantalla principal del portero (escena "Control de ingreso" en Main.storyboard):
/// elige la imagen del QR (Fotos en el simulador), la lee y la valida en el
/// servidor (regla 6.3.2). El resultado se abre con el segue "aResultado".
final class EscanerViewController: UIViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate {

    @IBOutlet weak var lblPortero: UILabel!
    @IBOutlet weak var lblEstado: UILabel!
    @IBOutlet weak var btnEscanear: UIButton!
    @IBOutlet weak var indicador: UIActivityIndicatorView!

    /// Lo entrega el Login.
    var perfil: Perfil?

    // Datos de la última validación, para pasarlos al resultado en prepare(for:sender:).
    private var ultimoToken: String?
    private var ultimaValidacion: Validacion?

    private let textoInicial = "Elige la imagen del QR que presenta la persona."

    override func viewDidLoad() {
        super.viewDidLoad()
        if let perfil {
            lblPortero.text = "Portero: \(perfil.nombreCompleto)"
        }
        mostrarEstado(textoInicial, error: false)
    }

    // MARK: - Elegir imagen y validar

    @IBAction func elegirImagen(_ sender: UIButton) {
        let picker = UIImagePickerController()
        picker.sourceType = .photoLibrary
        picker.delegate = self
        present(picker, animated: true)
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }

    func imagePickerController(_ picker: UIImagePickerController,
                               didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
        picker.dismiss(animated: true)
        guard let imagen = info[.originalImage] as? UIImage else { return }
        Task { await procesar(imagen) }
    }

    private func procesar(_ imagen: UIImage) async {
        // 1. Se extrae el texto del QR en el celular, sin red.
        guard let texto = LectorQR.leer(de: imagen) else {
            mostrarEstado("No se encontró un código QR en la imagen. Intenta con otra.", error: true)
            return
        }

        // 2. El servidor decide si es válido; si no, registra la denegación (regla 6.3.2).
        ocupado(true)
        defer { ocupado(false) }
        do {
            let validacion = try await APIClient.shared.validar(token: texto)
            mostrarEstado(textoInicial, error: false)
            ultimoToken = texto
            ultimaValidacion = validacion
            performSegue(withIdentifier: "aResultado", sender: self)
        } catch {
            manejar(error)
        }
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if segue.identifier == "aResultado",
           let resultado = segue.destination as? ResultadoViewController,
           let token = ultimoToken, let validacion = ultimaValidacion {
            resultado.configurar(token: token, validacion: validacion)
        } else if let turno = segue.destination as? MiTurnoViewController {
            turno.portero = perfil?.nombreCompleto ?? ""
        }
    }

    // MARK: - Estado y errores

    private func ocupado(_ ocupado: Bool) {
        btnEscanear.isEnabled = !ocupado
        if ocupado {
            lblEstado.text = "Validando..."
            indicador.startAnimating()
        } else {
            indicador.stopAnimating()
        }
    }

    private func mostrarEstado(_ texto: String, error: Bool) {
        lblEstado.text = texto
        lblEstado.textColor = error ? .systemRed : .secondaryLabel
    }

    private func manejar(_ error: Error) {
        if let apiError = error as? APIError, apiError.cierraSesion {
            let alerta = UIAlertController(title: "Sesión no válida", message: error.localizedDescription,
                                           preferredStyle: .alert)
            alerta.addAction(UIAlertAction(title: "Aceptar", style: .default) { [weak self] _ in
                self?.salir()
            })
            present(alerta, animated: true)
        } else {
            // Sin conexión no se valida ningún acceso (regla 6.3.10).
            mostrarEstado(error.localizedDescription, error: true)
        }
    }

    @IBAction func cerrarSesion(_ sender: UIBarButtonItem) {
        salir()
    }

    private func salir() {
        // Al cerrar sesión se borra lo guardado en el celular, que puede pasar a otro turno
        // (sección 8.3). El turno no se pierde: está en el servidor y se vuelve a descargar.
        Persistencia.borrarTodo()
        try? Auth.auth().signOut()
        dismiss(animated: true)
    }
}
