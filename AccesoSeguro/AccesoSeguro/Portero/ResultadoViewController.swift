import UIKit

/// Resultado de la validación (regla 6.3). Con VALIDADO muestra la foto y deja
/// confirmar o rechazar; con DENEGADO muestra el motivo, ya registrado por el servidor.
/// La tarjeta entra con UIKit Dynamics (sección 8.5).
final class ResultadoViewController: UIViewController, UIDynamicAnimatorDelegate {

    private let token: String
    private let validacion: Validacion
    private var foto: UIImage?

    private let tarjeta = UIView()
    private let imgFoto = UIImageView()
    private let lblTitulo = UILabel()
    private let lblNombre = UILabel()
    private let lblDetalle = UILabel()
    private let lblNota = UILabel()
    private let btnConfirmar = UIButton(configuration: .filled())
    private let btnRechazar = UIButton(configuration: .tinted())
    private let btnOtro = UIButton(configuration: .gray())

    private var animador: UIDynamicAnimator?
    private var animado = false

    init(token: String, validacion: Validacion) {
        self.token = token
        self.validacion = validacion
        // La foto llega dentro de la respuesta y vive solo en memoria (sección 8.2).
        self.foto = validacion.datosFoto.flatMap { UIImage(data: $0) }
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("ResultadoViewController se crea por código")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Resultado"
        view.backgroundColor = .systemBackground
        armarVista()
        if validacion.fueValidado {
            mostrarValidado()
        } else {
            mostrarDenegado()
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if !animado {
            animado = true
            animarEntrada(rebote: !validacion.fueValidado)
        }
    }

    // MARK: - Vista

    private func armarVista() {
        tarjeta.backgroundColor = .secondarySystemBackground
        tarjeta.layer.cornerRadius = 20
        tarjeta.layer.borderWidth = 3

        imgFoto.contentMode = .scaleAspectFill
        imgFoto.clipsToBounds = true
        imgFoto.layer.cornerRadius = 12
        imgFoto.tintColor = .systemRed
        imgFoto.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            imgFoto.widthAnchor.constraint(equalToConstant: 170),
            imgFoto.heightAnchor.constraint(equalToConstant: 170)
        ])

        lblTitulo.font = .systemFont(ofSize: 22, weight: .heavy)
        lblNombre.font = .preferredFont(forTextStyle: .title2)
        lblDetalle.font = .preferredFont(forTextStyle: .body)
        lblNota.font = .preferredFont(forTextStyle: .footnote)
        lblNota.textColor = .secondaryLabel
        for etiqueta in [lblTitulo, lblNombre, lblDetalle, lblNota] {
            etiqueta.textAlignment = .center
            etiqueta.numberOfLines = 0
        }

        let contenido = UIStackView(arrangedSubviews: [lblTitulo, imgFoto, lblNombre, lblDetalle, lblNota])
        contenido.axis = .vertical
        contenido.alignment = .center
        contenido.spacing = 12
        contenido.translatesAutoresizingMaskIntoConstraints = false
        tarjeta.addSubview(contenido)
        NSLayoutConstraint.activate([
            contenido.topAnchor.constraint(equalTo: tarjeta.topAnchor, constant: 20),
            contenido.bottomAnchor.constraint(equalTo: tarjeta.bottomAnchor, constant: -20),
            contenido.leadingAnchor.constraint(equalTo: tarjeta.leadingAnchor, constant: 16),
            contenido.trailingAnchor.constraint(equalTo: tarjeta.trailingAnchor, constant: -16)
        ])

        configurar(btnConfirmar, titulo: "Confirmar ingreso", icono: "checkmark.circle.fill", color: .systemGreen)
        configurar(btnRechazar, titulo: "Rechazar (no coincide)", icono: "xmark.circle.fill", color: .systemRed)
        configurar(btnOtro, titulo: "Escanear otro QR", icono: "qrcode.viewfinder", color: nil)
        btnConfirmar.addTarget(self, action: #selector(confirmar), for: .touchUpInside)
        btnRechazar.addTarget(self, action: #selector(rechazar), for: .touchUpInside)
        btnOtro.addTarget(self, action: #selector(volverAlEscaner), for: .touchUpInside)

        let botones = UIStackView(arrangedSubviews: [btnConfirmar, btnRechazar, btnOtro])
        botones.axis = .vertical
        botones.spacing = 12

        let pila = UIStackView(arrangedSubviews: [tarjeta, botones])
        pila.axis = .vertical
        pila.spacing = 24
        pila.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(pila)
        NSLayoutConstraint.activate([
            pila.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            pila.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            pila.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor)
        ])
    }

    private func configurar(_ boton: UIButton, titulo: String, icono: String, color: UIColor?) {
        boton.configuration?.title = titulo
        boton.configuration?.image = UIImage(systemName: icono)
        boton.configuration?.imagePadding = 8
        boton.configuration?.cornerStyle = .large
        boton.configuration?.buttonSize = .large
        if let color {
            boton.configuration?.baseBackgroundColor = color
            if boton === btnRechazar {
                boton.configuration?.baseForegroundColor = color
            }
        }
    }

    // MARK: - Estados

    private func mostrarValidado() {
        pintar(color: .systemGreen, titulo: "QR VÁLIDO")
        if let titular = validacion.titular {
            lblNombre.text = "\(titular.nombres) \(titular.apellidos)"
            let codigo = titular.codigoInstitucional.map { " · \($0)" } ?? ""
            lblDetalle.text = "\(titular.rol.capitalized)\(codigo)"
        }
        // Aviso, no bloquea (regla 6.3.9).
        if let ultimo = validacion.ultimoIngreso {
            let formato = RelativeDateTimeFormatter()
            formato.locale = Locale(identifier: "es_PE")
            formato.unitsStyle = .full
            lblNota.text = "Último ingreso: \(formato.localizedString(for: ultimo, relativeTo: Date()))"
        } else {
            lblNota.text = "Sin ingresos anteriores"
        }

        if let foto {
            imgFoto.image = foto
        } else {
            imgFoto.image = UIImage(systemName: "person.crop.square.badge.exclamationmark")
            imgFoto.contentMode = .scaleAspectFit
            lblNota.text = "No se pudo mostrar la foto. Vuelve a escanear el QR."
        }
        // Sin foto no hay confirmación (regla 6.3.5).
        btnConfirmar.isEnabled = foto != nil
    }

    private func mostrarDenegado() {
        pintar(color: .systemRed, titulo: "ACCESO DENEGADO")
        imgFoto.image = UIImage(systemName: "xmark.octagon.fill")
        imgFoto.contentMode = .scaleAspectFit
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
        lblNota.text = decision.yaRegistrado
            ? "Ya estaba registrado a las \(hora)."
            : "Registrado a las \(hora)."
        btnConfirmar.isHidden = true
        btnRechazar.isHidden = true
    }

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
        default: return "Acceso denegado"
        }
    }

    // MARK: - Confirmar o rechazar

    @objc private func confirmar() {
        Task { await decidir(confirmar: true, observacion: nil) }
    }

    @objc private func rechazar() {
        let alerta = UIAlertController(title: "Rechazar por suplantación",
                                       message: "La persona no coincide con la foto. Puedes agregar una observación (opcional).",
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
            btnConfirmar.isEnabled = foto != nil
            btnRechazar.isEnabled = true
            let alerta = UIAlertController(title: "No se registró la decisión",
                                           message: error.localizedDescription, preferredStyle: .alert)
            alerta.addAction(UIAlertAction(title: "Aceptar", style: .default))
            present(alerta, animated: true)
        }
    }

    @objc private func volverAlEscaner() {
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
