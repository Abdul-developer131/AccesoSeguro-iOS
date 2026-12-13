import UIKit
import FirebaseAuth
import LocalAuthentication

class CarnetViewController: UIViewController {
    @IBOutlet weak var lblNombre: UILabel!

    @IBOutlet weak var lblEstado: UILabel!

    @IBOutlet weak var imgQR: UIImageView!

    @IBOutlet weak var lblVigencia: UILabel!

    @IBOutlet weak var btnMostrarQR: UIButton!

    var perfil: Perfil?

    private var timerCuenta: Timer?
    // La cuenta regresiva usa la vigencia recibida, no el reloj del celular (regla 6.2.7).
    private var venceLocal: Date?
    private var pidiendoQR = false
    private var enPantalla = false
    private var desbloqueado = false
    private var guiaRevisada = false

    override func viewDidLoad() {
        super.viewDidLoad()
        imgQR.image = nil
        lblVigencia.text = ""
        if let perfil {
            Persistencia.guardar(perfil: perfil)
            mostrarPerfil(perfil)
        } else if let guardado = Persistencia.perfilGuardado() {
            mostrarPerfil(guardado)
        }
        mostrarBloqueado()
        // Al pasar a segundo plano el QR se vuelve a bloquear.
        NotificationCenter.default.addObserver(self, selector: #selector(bloquear),
                                               name: UIApplication.didEnterBackgroundNotification, object: nil)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        enPantalla = true
        Task { await prepararCarnet() }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        revisarGuiaYAviso()
    }

    private func revisarGuiaYAviso() {
        guard !guiaRevisada, let perfil = perfil ?? Persistencia.perfilGuardado() else { return }
        guiaRevisada = true
        if GuiaViewController.debeMostrarse(para: perfil.id) {
            GuiaViewController.marcarVista(para: perfil.id)
            GuiaViewController.presentar(desde: self) {
                Task { await AvisoVencimiento.programar(para: perfil) }
            }
        } else {
            Task { await AvisoVencimiento.programar(para: perfil) }
        }
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        enPantalla = false
        detenerQR()
    }

    private func prepararCarnet() async {
        if perfil == nil {
            do {
                let actual = try await APIClient.shared.perfil()
                Persistencia.guardar(perfil: actual)
                Task { await AvisoVencimiento.programar(para: actual) }
                perfil = actual
            } catch {
                manejarError(error)
                return
            }
        }
        if let perfil {
            mostrarPerfil(perfil)
        }
        guard desbloqueado else {
            mostrarBloqueado()
            return
        }
        await solicitarQR()
    }

    @IBAction func mostrarQR(_ sender: UIButton) {
        Task { await desbloquear() }
    }

    private func desbloquear() async {
        let contexto = LAContext()
        var error: NSError?
        // Sin Face ID ni código configurados no se muestra el QR (regla 6.2.4).
        guard contexto.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            lblVigencia.text = "Para mostrar el QR, configura Face ID o un código en tu iPhone (Ajustes > Face ID y código)."
            return
        }
        do {
            _ = try await contexto.evaluatePolicy(.deviceOwnerAuthentication,
                                                  localizedReason: "Desbloquea tu carnet para mostrar el QR")
            desbloqueado = true
            btnMostrarQR.isHidden = true
            await solicitarQR()
        } catch {
            lblVigencia.text = "No se pudo verificar tu identidad. Toca Mostrar QR para intentarlo de nuevo."
        }
    }

    @objc private func bloquear() {
        desbloqueado = false
        detenerQR()
        mostrarBloqueado()
    }

    private func mostrarBloqueado() {
        btnMostrarQR.isHidden = false
        lblVigencia.text = "Toca Mostrar QR y desbloquea con Face ID."
    }

    private func mostrarPerfil(_ perfil: Perfil) {
        lblNombre.text = perfil.nombreCompleto
        let rol = perfil.rol.capitalized
        if let dias = AvisoVencimiento.diasParaVencer(perfil), dias <= AvisoVencimiento.diasDeAnticipacion {
            let cuando = dias == 0 ? "Vence hoy" : "Vence el \(perfil.vigenciaParaMostrar)"
            let contrato = perfil.rol == "ESTUDIANTE" ? "renovar tu matrícula" : "renovar tu contrato"
            let texto = NSMutableAttributedString(string: "\(rol) · \(cuando)",
                                                  attributes: [.font: lblEstado.font ?? UIFont.systemFont(ofSize: 19)])
            texto.append(NSAttributedString(
                string: "\nAcércate a administración para \(contrato).",
                attributes: [.font: UIFont.preferredFont(forTextStyle: .footnote)]))
            lblEstado.numberOfLines = 0
            lblEstado.lineBreakMode = .byWordWrapping
            lblEstado.attributedText = texto
            lblEstado.textColor = .systemOrange
        } else {
            lblEstado.text = "\(rol) · Vigente hasta \(perfil.vigenciaParaMostrar)"
            lblEstado.textColor = .systemGreen
        }
    }

    private func solicitarQR() async {
        guard enPantalla, !pidiendoQR else { return }
        pidiendoQR = true
        defer { pidiendoQR = false }

        if imgQR.image == nil {
            lblVigencia.text = "Generando código..."
        }
        do {
            let qr = try await APIClient.shared.generarQR()
            guard enPantalla else { return }
            imgQR.image = GeneradorQR.imagen(texto: qr.token)
            venceLocal = Date().addingTimeInterval(TimeInterval(qr.vigenciaSegundos))
            actualizarCuentaRegresiva()
            iniciarCuentaRegresiva()
        } catch {
            manejarError(error)
        }
    }

    private func iniciarCuentaRegresiva() {
        timerCuenta?.invalidate()
        timerCuenta = Timer.scheduledTimer(timeInterval: 1.0, target: self,
                                           selector: #selector(actualizarCuentaRegresiva),
                                           userInfo: nil, repeats: true)
    }

    @objc private func actualizarCuentaRegresiva() {
        guard let venceLocal else { return }
        let restantes = Int(venceLocal.timeIntervalSinceNow.rounded(.up))
        if restantes > 0 {
            lblVigencia.text = "El código vence en \(restantes) s"
        } else {
            timerCuenta?.invalidate()
            lblVigencia.text = "Renovando código..."
            Task { await solicitarQR() }
        }
    }

    private func detenerQR() {
        timerCuenta?.invalidate()
        timerCuenta = nil
        venceLocal = nil
        imgQR.image = nil
    }

    private func manejarError(_ error: Error) {
        detenerQR()
        lblVigencia.text = error.localizedDescription

        if let apiError = error as? APIError, apiError.cierraSesion {
            lblEstado.text = "Acceso bloqueado"
            lblEstado.textColor = .systemRed
            let alerta = UIAlertController(title: "No puedes usar el carnet",
                                           message: error.localizedDescription,
                                           preferredStyle: .alert)
            alerta.addAction(UIAlertAction(title: "Aceptar", style: .default) { [weak self] _ in
                self?.cerrarSesion()
            })
            present(alerta, animated: true)
        } else {
            lblVigencia.text = "\(error.localizedDescription) Reintentando..."
            Task {
                try? await Task.sleep(for: .seconds(5))
                guard enPantalla else { return }
                await prepararCarnet()
            }
        }
    }

    @IBAction func btnCerrarSesion(_ sender: UIButton) {
        cerrarSesion()
    }

    private func cerrarSesion() {
        enPantalla = false
        detenerQR()
        Persistencia.borrarTodo()
        try? Auth.auth().signOut()
        dismiss(animated: true)
    }
}
