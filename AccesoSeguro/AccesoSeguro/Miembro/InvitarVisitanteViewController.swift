import UIKit

final class InvitarVisitanteViewController: UIViewController, UITextFieldDelegate {
    @IBOutlet weak var scroll: UIScrollView!
    @IBOutlet weak var txtNombres: UITextField!
    @IBOutlet weak var txtApellidos: UITextField!
    @IBOutlet weak var segTipoDocumento: UISegmentedControl!
    @IBOutlet weak var txtNumeroDocumento: UITextField!
    @IBOutlet weak var txtMotivo: UITextField!
    @IBOutlet weak var dpFecha: UIDatePicker!
    @IBOutlet weak var btnEnviar: UIButton!
    @IBOutlet weak var lblError: UILabel!
    @IBOutlet weak var indicador: UIActivityIndicatorView!

    private static let zonaLima = TimeZone(identifier: "America/Lima")!

    private static let formatoFecha: DateFormatter = {
        let formato = DateFormatter()
        formato.calendar = Calendar(identifier: .gregorian)
        formato.locale = Locale(identifier: "en_US_POSIX")
        formato.timeZone = TimeZone(identifier: "America/Lima")
        formato.dateFormat = "yyyy-MM-dd"
        return formato
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        lblError.text = nil
        let hoy = Date()
        dpFecha.timeZone = Self.zonaLima
        dpFecha.locale = Locale(identifier: "es_PE")
        dpFecha.minimumDate = hoy
        dpFecha.maximumDate = Calendar.current.date(byAdding: .day, value: 30, to: hoy)
        dpFecha.date = hoy
        scroll.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor).isActive = true
    }

    func textFieldShouldReturn(_ campo: UITextField) -> Bool {
        switch campo {
        case txtNombres: txtApellidos.becomeFirstResponder()
        case txtApellidos: txtNumeroDocumento.becomeFirstResponder()
        case txtNumeroDocumento: txtMotivo.becomeFirstResponder()
        default: campo.resignFirstResponder()
        }
        return true
    }

    @IBAction func enviar(_ sender: UIButton) {
        view.endEditing(true)
        let nombres = texto(txtNombres)
        let apellidos = texto(txtApellidos)
        let numero = texto(txtNumeroDocumento)
        let motivo = texto(txtMotivo)
        guard !nombres.isEmpty, !apellidos.isEmpty, !numero.isEmpty, !motivo.isEmpty else {
            lblError.text = "Completa todos los campos."
            return
        }
        let solicitud = SolicitudPase(nombres: nombres, apellidos: apellidos,
                                      tipoDocumentoId: segTipoDocumento.selectedSegmentIndex + 1,
                                      numeroDocumento: numero, motivo: motivo,
                                      fechaVisita: Self.formatoFecha.string(from: dpFecha.date))
        Task { await enviar(solicitud) }
    }

    private func enviar(_ solicitud: SolicitudPase) async {
        lblError.text = nil
        btnEnviar.isEnabled = false
        indicador.startAnimating()
        defer {
            indicador.stopAnimating()
            btnEnviar.isEnabled = true
        }
        do {
            let pase = try await APIClient.shared.solicitarPase(solicitud)
            let alerta = UIAlertController(
                title: "Invitación enviada",
                message: "\(pase.nombreCompleto), \(pase.fechaVisitaParaMostrar). Queda pendiente hasta que administración la apruebe.",
                preferredStyle: .alert)
            alerta.addAction(UIAlertAction(title: "Aceptar", style: .default) { [weak self] _ in
                self?.navigationController?.popViewController(animated: true)
            })
            present(alerta, animated: true)
        } catch {
            lblError.text = error.localizedDescription
        }
    }

    private func texto(_ campo: UITextField) -> String {
        (campo.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
