import UIKit
import FirebaseAuth

class LoginViewController: UIViewController {
    @IBOutlet weak var txtCorreo: UITextField!

    @IBOutlet weak var txtContraseña: UITextField!

    @IBOutlet weak var lblMensaje: UILabel!

    private var sesionRevisada = false

    override func viewDidLoad() {
        super.viewDidLoad()

        lblMensaje.text = ""
        lblMensaje.isHidden = true
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !sesionRevisada else { return }
        sesionRevisada = true
        restaurarSesion()
    }

    private func restaurarSesion() {
        // Sesión persistente: Firebase guarda la sesión en el Keychain.
        guard Auth.auth().currentUser != nil else { return }
        if let guardado = Persistencia.perfilGuardado(), guardado.esMiembro {
            abrirCarnet(con: nil)
        } else {
            Task { await entrarConSesionActual(restaurando: true) }
        }
    }

    private func mostrarError(_ texto: String) {
        lblMensaje.text = texto
        lblMensaje.isHidden = false
    }

    @IBAction func btnIngresar(_ sender: UIButton) {
        view.endEditing(true)

        let correo = txtCorreo.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let contraseña = txtContraseña.text ?? ""

        guard !correo.isEmpty, !contraseña.isEmpty else {
            mostrarError("Ingresa tu correo y contraseña.")
            return
        }

        guard correo.contains("@") else {
            mostrarError("El formato del correo no es correcto.")
            return
        }

        lblMensaje.isHidden = true
        sender.isEnabled = false

        Task {
            await iniciarSesion(correo: correo, contraseña: contraseña)
            sender.isEnabled = true
        }
    }

    @IBAction func olvideContrasena(_ sender: UIButton) {
        view.endEditing(true)
        let alerta = UIAlertController(title: "Recuperar contraseña",
                                       message: "Te enviaremos un enlace para crear una contraseña nueva.",
                                       preferredStyle: .alert)
        let correoEscrito = txtCorreo.text?.trimmingCharacters(in: .whitespacesAndNewlines)
        alerta.addTextField { campo in
            campo.placeholder = "Correo"
            campo.text = correoEscrito
            campo.keyboardType = .emailAddress
            campo.autocapitalizationType = .none
            campo.autocorrectionType = .no
        }
        let campoCorreo = alerta.textFields?.first
        alerta.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alerta.addAction(UIAlertAction(title: "Enviar", style: .default) { [weak self] _ in
            let correo = campoCorreo?.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            Task { await self?.enviarEnlace(a: correo) }
        })
        present(alerta, animated: true)
    }

    private func enviarEnlace(a correo: String) async {
        guard correo.contains("@"), correo.contains(".") else {
            mostrarError("Escribe tu correo para recuperar tu contraseña.")
            return
        }
        lblMensaje.isHidden = true
        Auth.auth().languageCode = "es"
        do {
            try await Auth.auth().sendPasswordReset(withEmail: correo)
        } catch {
            switch AuthErrorCode(rawValue: (error as NSError).code) {
            case .invalidEmail:
                mostrarError("El correo no tiene un formato válido. Revisa que no tenga espacios ni caracteres extra.")
                return
            case .networkError:
                mostrarError("No se pudo conectar. Revisa tu conexión e intenta de nuevo.")
                return
            case .tooManyRequests:
                mostrarError("Hiciste muchos intentos. Espera unos minutos e intenta de nuevo.")
                return
            // Misma respuesta exista o no la cuenta: no revela qué correos están registrados.
            default:
                break
            }
        }
        let aviso = UIAlertController(
            title: "Revisa tu correo",
            message: "Si el correo está registrado, te enviamos un enlace para crear una contraseña nueva.",
            preferredStyle: .alert)
        aviso.addAction(UIAlertAction(title: "Aceptar", style: .default))
        present(aviso, animated: true)
    }

    // Firebase devuelve sus mensajes en inglés: se traducen los casos del login.
    private func mensajeDeFirebase(_ error: Error) -> String {
        switch AuthErrorCode(rawValue: (error as NSError).code) {
        case .invalidCredential, .wrongPassword, .userNotFound:
            return "Correo o contraseña incorrectos."
        case .invalidEmail:
            return "El formato del correo no es correcto."
        case .userDisabled:
            return "Esta cuenta está deshabilitada. Acércate a administración."
        case .tooManyRequests:
            return "Hiciste muchos intentos. Espera unos minutos e intenta de nuevo."
        case .networkError:
            return "No se pudo conectar. Revisa tu conexión e intenta de nuevo."
        default:
            return "No se pudo iniciar sesión. Intenta de nuevo."
        }
    }

    private func iniciarSesion(correo: String, contraseña: String) async {
        do {
            _ = try await Auth.auth().signIn(withEmail: correo, password: contraseña)
        } catch {
            mostrarError(mensajeDeFirebase(error))
            return
        }

        await entrarConSesionActual(restaurando: false)
    }

    private func entrarConSesionActual(restaurando: Bool) async {
        do {
            let perfil = try await APIClient.shared.perfil()
            txtContraseña.text = ""

            if perfil.esMiembro {
                abrirCarnet(con: perfil)
            } else if perfil.esPortero {
                abrirEscaner(con: perfil)
            } else {
                cerrarSesion()
                mostrarError("Esta cuenta se usa en el portal web, no en la app.")
            }
        } catch {
            if restaurando, let apiError = error as? APIError, !apiError.cierraSesion {
                mostrarError(error.localizedDescription)
                return
            }
            cerrarSesion()
            mostrarError(error.localizedDescription)
        }
    }

    private func abrirCarnet(con perfil: Perfil?) {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        let carnetNavVC = storyboard.instantiateViewController(withIdentifier: "CarnetNavVC")
        if let nav = carnetNavVC as? UINavigationController,
           let carnet = nav.viewControllers.first as? CarnetViewController {
            carnet.perfil = perfil
        }
        carnetNavVC.modalPresentationStyle = .fullScreen
        present(carnetNavVC, animated: true)
    }

    private func abrirEscaner(con perfil: Perfil) {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        let porteroNavVC = storyboard.instantiateViewController(withIdentifier: "PorteroNavVC")
        if let nav = porteroNavVC as? UINavigationController,
           let escaner = nav.viewControllers.first as? EscanerViewController {
            escaner.perfil = perfil
        }
        porteroNavVC.modalPresentationStyle = .fullScreen
        present(porteroNavVC, animated: true)
    }

    private func cerrarSesion() {
        try? Auth.auth().signOut()
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        view.endEditing(true)
    }
}
