import UIKit
import FirebaseAuth

final class EscanerViewController: UIViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    @IBOutlet weak var lblPortero: UILabel!
    @IBOutlet weak var lblEstado: UILabel!
    @IBOutlet weak var btnEscanear: UIButton!
    @IBOutlet weak var indicador: UIActivityIndicatorView!

    var perfil: Perfil?

    private var ultimoToken: String?
    private var ultimaValidacion: Validacion?

    private let textoInicial = "Elige la imagen del QR que presenta la persona."

    override func viewDidLoad() {
        super.viewDidLoad()
        if let perfil {
            lblPortero.text = "Portero: \(perfil.nombreCompleto)"
        }
        mostrarEstado(textoInicial, error: false)
        // Íconos en lugar de texto para que el título de la barra no se corte.
        usarIcono(navigationItem.leftBarButtonItem, "list.bullet.rectangle", "Mi turno")
        usarIcono(navigationItem.rightBarButtonItem, "rectangle.portrait.and.arrow.right", "Cerrar sesión")
    }

    private func usarIcono(_ boton: UIBarButtonItem?, _ simbolo: String, _ nombre: String) {
        boton?.title = nil
        boton?.image = UIImage(systemName: simbolo)
        boton?.accessibilityLabel = nombre
    }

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
        guard let texto = LectorQR.leer(de: imagen) else {
            mostrarEstado("No se encontró un código QR en la imagen. Intenta con otra.", error: true)
            return
        }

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
            mostrarEstado(error.localizedDescription, error: true)
        }
    }

    @IBAction func cerrarSesion(_ sender: UIBarButtonItem) {
        salir()
    }

    private func salir() {
        Persistencia.borrarTodo()
        try? Auth.auth().signOut()
        dismiss(animated: true)
    }
}
