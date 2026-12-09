import UIKit
import FirebaseAuth

/// Pantalla principal del portero: elige la imagen del QR (Fotos en el simulador),
/// la lee con Vision y la valida en el servidor (regla 6.3.2).
/// Se arma por código para no tocar Main.storyboard.
final class EscanerViewController: UIViewController, UIImagePickerControllerDelegate, UINavigationControllerDelegate {

    private let perfil: Perfil

    private let lblPortero = UILabel()
    private let lblEstado = UILabel()
    private let btnEscanear = UIButton(configuration: .filled())
    private let indicador = UIActivityIndicatorView(style: .large)

    private let textoInicial = "Elige la imagen del QR que presenta la persona."

    init(perfil: Perfil) {
        self.perfil = perfil
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("EscanerViewController se crea por código")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Control de ingreso"
        view.backgroundColor = .systemBackground
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Cerrar sesión", style: .plain,
                                                            target: self, action: #selector(cerrarSesion))
        armarVista()
    }

    // MARK: - Vista

    private func armarVista() {
        let icono = UIImageView(image: UIImage(systemName: "qrcode.viewfinder"))
        icono.tintColor = .systemBlue
        icono.contentMode = .scaleAspectFit
        icono.heightAnchor.constraint(equalToConstant: 120).isActive = true

        lblPortero.text = "Portero: \(perfil.nombreCompleto)"
        lblPortero.font = .preferredFont(forTextStyle: .headline)
        lblPortero.textAlignment = .center

        lblEstado.text = textoInicial
        lblEstado.font = .preferredFont(forTextStyle: .subheadline)
        lblEstado.textColor = .secondaryLabel
        lblEstado.textAlignment = .center
        lblEstado.numberOfLines = 0

        btnEscanear.configuration?.title = "Escanear QR"
        btnEscanear.configuration?.image = UIImage(systemName: "photo.on.rectangle")
        btnEscanear.configuration?.imagePadding = 8
        btnEscanear.configuration?.cornerStyle = .large
        btnEscanear.configuration?.buttonSize = .large
        btnEscanear.addTarget(self, action: #selector(elegirImagen), for: .touchUpInside)

        indicador.hidesWhenStopped = true

        let pila = UIStackView(arrangedSubviews: [icono, lblPortero, lblEstado, btnEscanear, indicador])
        pila.axis = .vertical
        pila.spacing = 20
        pila.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(pila)

        NSLayoutConstraint.activate([
            pila.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor),
            pila.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor, constant: 16),
            pila.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor, constant: -16)
        ])
    }

    // MARK: - Elegir imagen y validar

    @objc private func elegirImagen() {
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
        // 1. Vision extrae el texto del QR (en el celular, sin red).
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
            let resultado = ResultadoViewController(token: texto, validacion: validacion)
            navigationController?.pushViewController(resultado, animated: true)
        } catch {
            manejar(error)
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
                self?.cerrarSesion()
            })
            present(alerta, animated: true)
        } else {
            // Sin conexión no se valida ningún acceso (regla 6.3.10).
            mostrarEstado(error.localizedDescription, error: true)
        }
    }

    @objc private func cerrarSesion() {
        try? Auth.auth().signOut()
        dismiss(animated: true)
    }
}
