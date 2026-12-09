import UIKit

/// Formulario "Invitar visitante" (escena en Main.storyboard, sección 6.5).
/// El pase queda pendiente hasta que administración lo apruebe en el portal.
/// Las reglas (formato del documento, fecha, máximo 3 por día) las valida la API;
/// aquí solo se exige que no falten datos y se muestra el mensaje de la API.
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

    /// Fecha de la visita como la espera la API: "aaaa-mm-dd" en hora de Lima.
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
        // El rango depende del día de hoy, por eso se fija aquí y no en el storyboard:
        // desde hoy hasta 30 días adelante, en hora de Lima (como la API).
        let hoy = Date()
        dpFecha.timeZone = Self.zonaLima
        dpFecha.minimumDate = hoy
        dpFecha.maximumDate = Calendar.current.date(byAdding: .day, value: 30, to: hoy)
        dpFecha.date = hoy
        // El formulario sube con el teclado; en el storyboard esta restricción es provisional.
        scroll.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor).isActive = true
    }

    /// "Siguiente" pasa al campo que sigue; en el último, cierra el teclado.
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
        // Segmentos en el orden del catálogo TIPO_DOCUMENTO: 1 DNI, 2 C.E., 3 pasaporte.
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
            // Mensaje de la API: documento inválido, fecha fuera de rango, límite de 3...
            lblError.text = error.localizedDescription
        }
    }

    private func texto(_ campo: UITextField) -> String {
        (campo.text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
