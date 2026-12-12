import UIKit
import FirebaseAuth
import LocalAuthentication

class CarnetViewController: UIViewController {

    @IBOutlet weak var lblNombre: UILabel!

    @IBOutlet weak var lblEstado: UILabel!

    @IBOutlet weak var imgQR: UIImageView!

    @IBOutlet weak var lblVigencia: UILabel!

    /// "Mostrar QR": pide Face ID (o el código del celular) antes de mostrar el QR (regla 6.2.3).
    @IBOutlet weak var btnMostrarQR: UIButton!

    /// Lo entrega el Login para no pedir /api/me dos veces. Si es nil, se pide aquí.
    var perfil: Perfil?

    private var timerCuenta: Timer?
    /// Momento en que vence el QR mostrado, medido con el reloj del celular desde
    /// que llegó la respuesta (vigenciaSegundos), no con venceEn (regla 6.2.7).
    private var venceLocal: Date?
    private var pidiendoQR = false
    private var enPantalla = false
    /// true después de Face ID; vuelve a false cuando la app pasa a segundo plano.
    private var desbloqueado = false
    /// La guía inicial y el aviso de vencimiento se revisan una sola vez por pantalla.
    private var guiaRevisada = false

    override func viewDidLoad() {
        super.viewDidLoad()
        imgQR.image = nil
        lblVigencia.text = ""
        if let perfil {
            // Viene del login, recién consultado a la API: se guarda en Core Data.
            Persistencia.guardar(perfil: perfil)
            mostrarPerfil(perfil)
        } else if let guardado = Persistencia.perfilGuardado() {
            // Se muestra al instante lo guardado; prepararCarnet lo actualiza desde la API.
            mostrarPerfil(guardado)
        }
        mostrarBloqueado()
        // Si la app pasa a segundo plano, el QR se vuelve a bloquear (regla 6.2.3).
        NotificationCenter.default.addObserver(self, selector: #selector(bloquear),
                                               name: UIApplication.didEnterBackgroundNotification, object: nil)
    }

    // El QR se pide al aparecer (también al volver del historial) y se descarta
    // al salir: así no se queda un QR viejo en pantalla ni un timer detenido.
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        enPantalla = true
        Task { await prepararCarnet() }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        revisarGuiaYAviso()
    }

    /// Primera vez de la cuenta: la guía inicial (sección 8.5). El permiso de notificaciones
    /// del aviso de vencimiento se pide al cerrarla, para que no aparezca encima de la guía.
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

    // MARK: - Perfil

    private func prepararCarnet() async {
        if perfil == nil {
            do {
                let actual = try await APIClient.shared.perfil()
                Persistencia.guardar(perfil: actual)
                // Aparte: el pedido de permiso no debe detener el carnet.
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
        // El QR solo se pide al servidor después de Face ID.
        guard desbloqueado else {
            mostrarBloqueado()
            return
        }
        await solicitarQR()
    }

    // MARK: - Face ID (sección 8.4)

    @IBAction func mostrarQR(_ sender: UIButton) {
        Task { await desbloquear() }
    }

    /// Face ID con el código del celular como respaldo (.deviceOwnerAuthentication).
    /// Verifica al dueño del celular; la identidad de la persona la confirma el portero con la foto.
    private func desbloquear() async {
        let contexto = LAContext()
        var error: NSError?
        // Sin Face ID ni código configurados, cualquiera que tome el celular podría
        // mostrar el QR: no se muestra (regla 6.2.4).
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
        // La API solo responde el perfil si la cuenta está activa y vigente.
        let rol = perfil.rol.capitalized
        // Indicador del aviso de vencimiento (sección 8.5): queda a la vista aunque se
        // haya descartado la notificación.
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

    // MARK: - QR

    private func solicitarQR() async {
        guard enPantalla, !pidiendoQR else { return }
        pidiendoQR = true
        defer { pidiendoQR = false }

        if imgQR.image == nil {
            lblVigencia.text = "Generando código..."
        }
        do {
            let qr = try await APIClient.shared.generarQR()
            // Si el usuario salió de la pantalla mientras llegaba la respuesta, no se muestra.
            guard enPantalla else { return }
            // Core Image solo dibuja el token que emitió el servidor; la imagen vive en memoria.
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
            // Vencido: se pide uno nuevo automáticamente (regla 6.2.6).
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

    // MARK: - Errores y sesión

    private func manejarError(_ error: Error) {
        detenerQR()
        lblVigencia.text = error.localizedDescription

        if let apiError = error as? APIError, apiError.cierraSesion {
            // Cuenta desactivada o vencida mientras estaba en la app (regla 6.1.5).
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
            // Sin conexión con el servidor: se reintenta en 5 s mientras la pantalla siga abierta.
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
        // Al cerrar sesión se borra lo guardado en el celular (sección 8.3).
        Persistencia.borrarTodo()
        try? Auth.auth().signOut()
        dismiss(animated: true)
    }
}
