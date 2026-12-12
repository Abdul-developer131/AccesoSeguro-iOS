import UIKit

/// Resultado de la validación (escena "Resultado" en Main.storyboard, regla 6.3).
/// Con VALIDADO muestra la foto (o, si es un visitante, sus datos para compararlos
/// con el DNI) y deja confirmar o rechazar; con DENEGADO muestra el motivo, ya
/// registrado por el servidor. El diseño está en el storyboard; aquí
/// solo cambia lo que depende del resultado (textos, colores, botones visibles).
/// La tarjeta entra con UIKit Dynamics (sección 8.5).
final class ResultadoViewController: UIViewController, UIDynamicAnimatorDelegate {

    @IBOutlet weak var tarjeta: UIView!
    @IBOutlet weak var imgFoto: UIImageView!
    @IBOutlet weak var lblTitulo: UILabel!
    @IBOutlet weak var lblNombre: UILabel!
    @IBOutlet weak var lblDetalle: UILabel!
    @IBOutlet weak var lblNota: UILabel!
    @IBOutlet weak var btnConfirmar: UIButton!
    @IBOutlet weak var btnRechazar: UIButton!

    private var token = ""
    private var validacion: Validacion?
    private var foto: UIImage?

    /// Sin foto no hay confirmación (regla 6.3.5); el visitante no tiene foto:
    /// se compara con su DNI (sección 6.5).
    private var puedeConfirmar: Bool { validacion?.esVisitante == true || foto != nil }

    private var animador: UIDynamicAnimator?
    private var animado = false

    /// Lo llama el escáner en prepare(for:sender:) antes de mostrar la pantalla.
    func configurar(token: String, validacion: Validacion) {
        self.token = token
        self.validacion = validacion
        // La foto llega dentro de la respuesta y vive solo en memoria (sección 8.2).
        self.foto = validacion.datosFoto.flatMap { UIImage(data: $0) }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        guard let validacion else { return }
        if validacion.fueValidado {
            mostrarValidado(validacion)
        } else {
            mostrarDenegado(validacion)
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if !animado, let validacion {
            animado = true
            animarEntrada(rebote: !validacion.fueValidado)
        }
    }

    // MARK: - Estados

    private func mostrarValidado(_ validacion: Validacion) {
        if validacion.esVisitante, let visitante = validacion.visitante {
            mostrarVisitante(visitante)
            return
        }
        pintar(color: .systemGreen, titulo: "QR VÁLIDO")
        if let titular = validacion.titular {
            lblNombre.text = "\(titular.nombres) \(titular.apellidos)"
            let codigo = titular.codigoInstitucional.map { " · \($0)" } ?? ""
            lblDetalle.text = "\(titular.rol.capitalized)\(codigo)"
        }
        // Avisos, no bloquean (regla 6.3.9 y alerta de suplantación de la sección 5).
        let formato = RelativeDateTimeFormatter()
        formato.locale = Locale(identifier: "es_PE")
        formato.unitsStyle = .full
        let ingreso = validacion.ultimoIngreso.map {
            "Último ingreso: \(formato.localizedString(for: $0, relativeTo: Date()))"
        } ?? "Sin ingresos anteriores"
        if let suplantacion = validacion.ultimaSuplantacion {
            let cuando = formato.localizedString(for: suplantacion, relativeTo: Date())
            lblNota.textColor = .systemOrange
            lblNota.text = "⚠ Intento de suplantación con esta cuenta \(cuando). Revisa la foto con cuidado.\n\(ingreso)"
        } else {
            lblNota.text = ingreso
        }

        if let foto {
            imgFoto.image = foto
        } else {
            imgFoto.contentMode = .scaleAspectFit
            imgFoto.tintColor = .systemRed
            imgFoto.image = UIImage(systemName: "person.crop.square.badge.exclamationmark")
            lblNota.textColor = .secondaryLabel
            lblNota.text = "No se pudo mostrar la foto. Vuelve a escanear el QR."
        }
        btnConfirmar.isEnabled = puedeConfirmar
    }

    /// Pase de visitante (sección 6.5): sin foto; el portero compara nombre y documento con el DNI físico.
    private func mostrarVisitante(_ visitante: Visitante) {
        pintar(color: .systemGreen, titulo: "VISITANTE")
        imgFoto.contentMode = .scaleAspectFit
        imgFoto.tintColor = .systemGreen
        imgFoto.image = UIImage(systemName: "person.text.rectangle")
        lblNombre.text = "\(visitante.nombres) \(visitante.apellidos)"
        lblDetalle.text = "\(nombreTipoDocumento(visitante.tipoDocumento)) \(visitante.numeroDocumento)"
        let r = visitante.responsable
        let origen = visitante.empresa.map { "\($0) · registrado por \(r.nombres) \(r.apellidos)" }
            ?? "Invitado por \(r.nombres) \(r.apellidos) (\(r.rol.capitalized))"
        lblNota.text = "\(origen)\nMotivo: \(visitante.motivo)\nCompara nombre y documento con el DNI físico."
        btnConfirmar.isEnabled = puedeConfirmar
    }

    private func mostrarDenegado(_ validacion: Validacion) {
        pintar(color: .systemRed, titulo: "ACCESO DENEGADO")
        imgFoto.contentMode = .scaleAspectFit
        imgFoto.tintColor = .systemRed
        imgFoto.image = UIImage(systemName: "xmark.octagon.fill")
        lblNombre.text = titulo(motivo: validacion.motivo)
        lblDetalle.text = validacion.mensaje
        lblNota.text = "La denegación quedó registrada."
        btnConfirmar.isHidden = true
        btnRechazar.isHidden = true
    }

    private func mostrarDecision(_ decision: Decision) {
        // El contenido cambia de tamaño: la tarjeta debe volver a Auto Layout.
        soltarAnimacion()
        let ingreso = decision.resultado == "INGRESO"
        pintar(color: ingreso ? .systemGreen : .systemRed,
               titulo: ingreso ? "INGRESO REGISTRADO" : "RECHAZADO POR SUPLANTACIÓN")
        let hora = DateFormatter.localizedString(from: decision.registradoEn, dateStyle: .none, timeStyle: .medium)
        lblNota.textColor = .secondaryLabel
        lblNota.text = decision.yaRegistrado
            ? "Ya estaba registrado a las \(hora)."
            : "Registrado a las \(hora)."
        btnConfirmar.isHidden = true
        btnRechazar.isHidden = true
    }

    /// Color del resultado: el grosor y las esquinas del borde están en el storyboard.
    private func pintar(color: UIColor, titulo: String) {
        lblTitulo.text = titulo
        lblTitulo.textColor = color
        tarjeta.layer.borderColor = color.cgColor
    }

    private func titulo(motivo: String?) -> String {
        switch motivo {
        case "QR_INVALIDO": return "QR no reconocido"
        case "QR_VENCIDO": return "QR vencido"
        case "QR_USADO": return "QR ya usado"
        case "CUENTA_INACTIVA": return "Cuenta inactiva"
        case "VIGENCIA_VENCIDA": return "Matrícula o contrato vencido"
        case "PASE_FUERA_DE_FECHA": return "Pase para otro día"
        case "RESPONSABLE_NO_HABILITADO": return "Pase sin responsable habilitado"
        default: return "Acceso denegado"
        }
    }

    // MARK: - Confirmar o rechazar

    @IBAction func confirmar(_ sender: UIButton) {
        Task { await decidir(confirmar: true, observacion: nil) }
    }

    @IBAction func rechazar(_ sender: UIButton) {
        let contraQue = validacion?.esVisitante == true ? "el DNI del pase" : "la foto"
        let alerta = UIAlertController(title: "Rechazar por suplantación",
                                       message: "La persona no coincide con \(contraQue). Puedes agregar una observación (opcional).",
                                       preferredStyle: .alert)
        alerta.addTextField { campo in
            campo.placeholder = "Observación"
        }
        alerta.addAction(UIAlertAction(title: "Cancelar", style: .cancel))
        alerta.addAction(UIAlertAction(title: "Rechazar", style: .destructive) { [weak self, weak alerta] _ in
            let observacion = alerta?.textFields?.first?.text
            Task { await self?.decidir(confirmar: false, observacion: observacion) }
        })
        present(alerta, animated: true)
    }

    private func decidir(confirmar: Bool, observacion: String?) async {
        btnConfirmar.isEnabled = false
        btnRechazar.isEnabled = false
        do {
            let decision: Decision
            if confirmar {
                decision = try await APIClient.shared.confirmar(token: token)
            } else {
                decision = try await APIClient.shared.rechazar(token: token, observacion: observacion)
            }
            mostrarDecision(decision)
        } catch {
            // Se puede reintentar sin duplicar nada: la API es idempotente (regla 6.3.7).
            btnConfirmar.isEnabled = puedeConfirmar
            btnRechazar.isEnabled = true
            let alerta = UIAlertController(title: "No se registró la decisión",
                                           message: error.localizedDescription, preferredStyle: .alert)
            alerta.addAction(UIAlertAction(title: "Aceptar", style: .default))
            present(alerta, animated: true)
        }
    }

    @IBAction func volverAlEscaner(_ sender: UIButton) {
        navigationController?.popViewController(animated: true)
    }

    // MARK: - Animación (UIKit Dynamics)

    /// Válido: la tarjeta cae y se ajusta a su lugar (UISnapBehavior).
    /// Denegado: cae con gravedad y rebota contra un límite (UIGravityBehavior + UICollisionBehavior).
    private func animarEntrada(rebote: Bool) {
        view.layoutIfNeeded()
        // Las coordenadas de UIKit Dynamics son las de la vista de referencia:
        // se usa la vista que contiene a la tarjeta para que center y destino coincidan.
        guard let referencia = tarjeta.superview else { return }
        let destino = tarjeta.center
        tarjeta.center = CGPoint(x: destino.x, y: destino.y - view.bounds.height)

        let animador = UIDynamicAnimator(referenceView: referencia)
        animador.delegate = self
        let sinGiro = UIDynamicItemBehavior(items: [tarjeta])
        sinGiro.allowsRotation = false

        if rebote {
            sinGiro.elasticity = 0.45
            let gravedad = UIGravityBehavior(items: [tarjeta])
            gravedad.magnitude = 3
            let choque = UICollisionBehavior(items: [tarjeta])
            let piso = destino.y + tarjeta.bounds.height / 2
            choque.addBoundary(withIdentifier: "piso" as NSString,
                               from: CGPoint(x: 0, y: piso),
                               to: CGPoint(x: referencia.bounds.width, y: piso))
            animador.addBehavior(gravedad)
            animador.addBehavior(choque)
        } else {
            let ajuste = UISnapBehavior(item: tarjeta, snapTo: destino)
            ajuste.damping = 0.55
            animador.addBehavior(ajuste)
        }
        animador.addBehavior(sinGiro)
        self.animador = animador
    }

    /// Cuando la tarjeta se detiene, se quitan los comportamientos: si UIKit Dynamics
    /// la siguiera sujetando, no podría crecer cuando cambia el contenido.
    func dynamicAnimatorDidPause(_ animator: UIDynamicAnimator) {
        soltarAnimacion()
    }

    private func soltarAnimacion() {
        animador?.removeAllBehaviors()
        animador = nil
        view.setNeedsLayout()
        view.layoutIfNeeded()
    }
}
