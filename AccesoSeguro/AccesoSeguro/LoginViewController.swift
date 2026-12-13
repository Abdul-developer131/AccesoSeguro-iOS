import UIKit
import FirebaseAuth

class LoginViewController: UIViewController {

    @IBOutlet weak var txtCorreo: UITextField!

    @IBOutlet weak var txtContraseña: UITextField!

    @IBOutlet weak var lblMensaje: UILabel!

    /// La sesión guardada se revisa una sola vez, al abrir la app.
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

    /// Sesión persistente (regla 6.1.4): Firebase guarda la sesión en el Keychain, así que
    /// al volver a abrir la app no se piden de nuevo el correo y la contraseña.
    private func restaurarSesion() {
        guard Auth.auth().currentUser != nil else { return }
        if let guardado = Persistencia.perfilGuardado(), guardado.esMiembro {
            // Miembro: el carnet abre al instante con el perfil guardado en Core Data
            // y lo actualiza desde la API; el QR sigue pidiendo Face ID.
            abrirCarnet(con: nil)
        } else {
            // Portero (no guarda perfil): la API dice qué pantalla corresponde.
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
        sender.isEnabled = false  // evita dos inicios de sesión a la vez

        Task {
            await iniciarSesion(correo: correo, contraseña: contraseña)
            sender.isEnabled = true
        }
    }

    // MARK: - Recuperar contraseña

    /// "¿Olvidaste tu contraseña?": Firebase envía un enlace para que el usuario defina una
    /// contraseña nueva. Nadie del instituto la conoce (regla 6.1.3). No usa la API.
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
        // Se guarda el campo y no la alerta: cuando iOS ejecuta la acción, la alerta ya se
        // cerró y una referencia débil a ella puede llegar vacía (el correo quedaría en "").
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
        Auth.auth().languageCode = "es"   // el correo de Firebase llega en español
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
            default:
                // Otros errores (p. ej. cuenta inexistente) reciben la misma respuesta:
                // así la pantalla no revela qué correos están registrados.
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

    // MARK: - Inicio de sesión

    private func iniciarSesion(correo: String, contraseña: String) async {
        // 1. Firebase comprueba el correo y la contraseña: dice QUIÉN es (autenticación).
        do {
            _ = try await Auth.auth().signIn(withEmail: correo, password: contraseña)
        } catch {
            mostrarError("Error de acceso: \(error.localizedDescription)")
            return
        }

        // 2. La API decide si PUEDE usar la app y con qué rol (autorización, regla 6.1.2).
        await entrarConSesionActual(restaurando: false)
    }

    /// Abre la pantalla del rol del usuario con sesión en Firebase, según GET /api/me.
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
            // Al restaurar sin conexión, la sesión se conserva para el próximo intento.
            if restaurando, let apiError = error as? APIError, !apiError.cierraSesion {
                mostrarError(error.localizedDescription)
                return
            }
            // Sin un perfil válido (no registrada, inactiva, vencida o sin servidor)
            // la sesión de Firebase no se queda abierta (regla 6.1.5).
            cerrarSesion()
            mostrarError(error.localizedDescription)
        }
    }

    /// - Parameter perfil: el recién consultado a la API; nil al restaurar la sesión
    ///   (el carnet usa el guardado en Core Data y lo actualiza).
    private func abrirCarnet(con perfil: Perfil?) {
        let storyboard = UIStoryboard(name: "Main", bundle: nil)
        let carnetNavVC = storyboard.instantiateViewController(withIdentifier: "CarnetNavVC")
        // Se entrega el perfil al carnet para no pedir /api/me dos veces.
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
        // Se entrega el perfil al escáner para mostrar el nombre del portero.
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

    // método propio de UIViewController
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        // oculta el teclado al pulsar un espacio vacío de la pantalla
        view.endEditing(true)
    }
}
