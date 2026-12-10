import UIKit

/// "Mis accesos" (escena en Main.storyboard, sección 8.1): ingresos y también los
/// intentos denegados con la cuenta (p. ej. una suplantación).
///
/// La tabla siempre lee de Core Data (AccesoGuardado). Al abrir la pantalla se pide
/// la lista a la API (GET /api/me/accesos) y se reemplaza la caché; sin conexión se
/// muestra lo último guardado (sección 8.3).
class HistorialViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    @IBOutlet weak var tblHistorial: UITableView!

    private var accesos: [AccesoGuardado] = []
    /// Mensaje del último intento fallido de actualizar desde la API, o nil.
    private var sinConexion: String?

    private let formatoFecha: DateFormatter = {
        let formato = DateFormatter()
        formato.locale = Locale(identifier: "es_PE")
        formato.dateFormat = "dd/MM/yyyy · HH:mm"
        return formato
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        tblHistorial.dataSource = self
        tblHistorial.delegate = self
        // Primero lo guardado (aparece al instante), luego lo actualizado.
        mostrarGuardados()
        Task { await actualizar() }
    }

    private func actualizar() async {
        do {
            let lista = try await APIClient.shared.misAccesos()
            Persistencia.guardar(accesos: lista)
            sinConexion = nil
        } catch {
            // Sin conexión (o error de la API): se queda lo guardado.
            sinConexion = error.localizedDescription
        }
        mostrarGuardados()
    }

    private func mostrarGuardados() {
        accesos = Persistencia.accesosGuardados()
        tblHistorial.reloadData()
        title = sinConexion != nil && !accesos.isEmpty ? "Mis accesos (guardados)" : "Mis accesos"
        if accesos.isEmpty {
            let etiqueta = UILabel()
            etiqueta.text = sinConexion ?? "Aún no tienes accesos registrados."
            etiqueta.numberOfLines = 0
            etiqueta.textColor = .secondaryLabel
            etiqueta.textAlignment = .center
            tblHistorial.backgroundView = etiqueta
        } else {
            tblHistorial.backgroundView = nil
        }
    }

    // MARK: - Tabla

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        accesos.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let celda = tableView.dequeueReusableCell(withIdentifier: "CeldaAcceso", for: indexPath)
        let acceso = accesos[indexPath.row]
        let ingreso = acceso.resultado == "INGRESO"
        celda.textLabel?.text = ingreso ? "Ingreso" : "Denegado: \(descripcion(acceso.resultado))"
        celda.textLabel?.textColor = ingreso ? .systemGreen : .systemRed
        let portero = acceso.portero.map { " · Portero: \($0)" } ?? ""
        celda.detailTextLabel?.text = formatoFecha.string(from: acceso.registradoEn) + portero
        celda.selectionStyle = .none
        return celda
    }

    private func descripcion(_ motivo: String) -> String {
        switch motivo {
        case "SUPLANTACION": return "la persona no coincidía con tu foto"
        case "QR_VENCIDO": return "QR vencido"
        case "QR_USADO": return "QR ya usado"
        case "CUENTA_INACTIVA": return "cuenta inactiva"
        case "VIGENCIA_VENCIDA": return "matrícula o contrato vencido"
        default: return motivo.lowercased()
        }
    }
}
