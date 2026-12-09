import UIKit
import FirebaseAuth

class LoginViewController: UIViewController {

    @IBOutlet weak var txtCorreo: UITextField!

    @IBOutlet weak var txtContraseña: UITextField!

    @IBOutlet weak var lblMensaje: UILabel!

    override func viewDidLoad() {
        super.viewDidLoad()

        lblMensaje.text = ""
        lblMensaje.isHidden = true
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

    private func iniciarSesion(correo: String, contraseña: String) async {
        // 1. Firebase comprueba el correo y la contraseña: dice QUIÉN es (autenticación).
        do {
            _ = try await Auth.auth().signIn(withEmail: correo, password: contraseña)
        } catch {
            mostrarError("Error de acceso: \(error.localizedDescription)")
            return
        }

        // 2. La API decide si PUEDE usar la app y con qué rol (autorización, regla 6.1.2).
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
            // Sin un perfil válido (no registrada, inactiva, vencida o sin servidor)
            // la sesión de Firebase no se queda abierta (regla 6.1.5).
            cerrarSesion()
            mostrarError(error.localizedDescription)
        }
    }

    private func abrirCarnet(con perfil: Perfil) {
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
