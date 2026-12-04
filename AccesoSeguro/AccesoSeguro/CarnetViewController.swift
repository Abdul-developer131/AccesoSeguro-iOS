import UIKit
import FirebaseAuth
import CoreImage

class CarnetViewController: UIViewController {

    @IBOutlet weak var lblNombre: UILabel!

    @IBOutlet weak var lblEstado: UILabel!

    @IBOutlet weak var imgQR: UIImageView!

    @IBOutlet weak var lblVigencia: UILabel!

    /// Lo entrega el Login para no pedir /api/me dos veces. Si es nil, se pide aquí.
    var perfil: Perfil?

    private var timerCuenta: Timer?
    /// Momento en que vence el QR mostrado, medido con el reloj del celular desde
    /// que llegó la respuesta (vigenciaSegundos), no con venceEn (regla 6.2.7).
    private var venceLocal: Date?
    private var pidiendoQR = false
    private var enPantalla = false

    override func viewDidLoad() {
        super.viewDidLoad()
        imgQR.image = nil
        lblVigencia.text = ""
        if let perfil {
            mostrarPerfil(perfil)
        }
    }

    // El QR se pide al aparecer (también al volver del historial) y se descarta
    // al salir: así no se queda un QR viejo en pantalla ni un timer detenido.
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        enPantalla = true
        Task { await prepararCarnet() }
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
                perfil = try await APIClient.shared.perfil()
            } catch {
                manejarError(error)
                return
            }
        }
        if let perfil {
            mostrarPerfil(perfil)
        }
        await solicitarQR()
    }

    private func mostrarPerfil(_ perfil: Perfil) {
        lblNombre.text = perfil.nombreCompleto
        // La API solo responde el perfil si la cuenta está activa y vigente.
        lblEstado.text = "\(perfil.rol.capitalized) · Vigente hasta \(perfil.vigenciaParaMostrar)"
        lblEstado.textColor = .systemGreen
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
            imgQR.image = generarImagenQR(texto: qr.token)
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

    private func generarImagenQR(texto: String) -> UIImage? {
        let data = Data(texto.utf8)
        guard let filtro = CIFilter(name: "CIQRCodeGenerator") else { return nil }
        filtro.setValue(data, forKey: "inputMessage")
        filtro.setValue("M", forKey: "inputCorrectionLevel")

        guard let ciImage = filtro.outputImage else { return nil }

        let escala = CGAffineTransform(scaleX: 10, y: 10)
        let qrEscalado = ciImage.transformed(by: escala)

        let context = CIContext()
        guard let cgImage = context.createCGImage(qrEscalado, from: qrEscalado.extent) else { return nil }

        return UIImage(cgImage: cgImage)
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
        try? Auth.auth().signOut()
        dismiss(animated: true)
    }
}
