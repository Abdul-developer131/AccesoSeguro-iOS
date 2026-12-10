import UIKit
import FirebaseAuth

/// "Mis invitaciones" (escena en Main.storyboard, sección 6.5): los pases de
/// visitante del miembro con su estado. El botón + abre el formulario; un pase
/// aprobado abre su QR para compartirlo; un pase pendiente se anula deslizándolo.
final class MisInvitacionesViewController: UITableViewController {

    private var pases: [Pase] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        // Deslizar hacia abajo vuelve a consultar (p. ej. después de que administración aprueba).
        refreshControl = UIRefreshControl()
        refreshControl?.addTarget(self, action: #selector(actualizar), for: .valueChanged)
    }

    // Se recarga al aparecer: también al volver del formulario con un pase nuevo.
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        Task { await cargar() }
    }

    @objc private func actualizar() {
        Task { await cargar() }
    }

    private func cargar() async {
        defer { refreshControl?.endRefreshing() }
        do {
            pases = try await APIClient.shared.pases()
            tableView.reloadData()
            mostrarVacio(pases.isEmpty)
        } catch {
            mostrarError(error)
        }
    }

    private func mostrarVacio(_ vacio: Bool) {
        guard vacio else {
            tableView.backgroundView = nil
            return
        }
        let etiqueta = UILabel()
        etiqueta.text = "Aún no invitaste a nadie.\nToca + para invitar a un visitante."
        etiqueta.numberOfLines = 0
        etiqueta.textAlignment = .center
        etiqueta.textColor = .secondaryLabel
        tableView.backgroundView = etiqueta
    }

    // MARK: - Tabla

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        pases.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let celda = tableView.dequeueReusableCell(withIdentifier: "CeldaPase", for: indexPath)
        let pase = pases[indexPath.row]
        let (estado, color) = textoEstado(pase)
        celda.textLabel?.text = pase.nombreCompleto
        celda.detailTextLabel?.text = "\(pase.fechaVisitaParaMostrar) · \(estado)"
        celda.detailTextLabel?.textColor = color
        // Solo un pase aprobado tiene pantalla de detalle (su QR).
        celda.accessoryType = pase.qr != nil ? .disclosureIndicator : .none
        return celda
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let pase = pases[indexPath.row]
        switch pase.estado {
        case "APROBADO":
            performSegue(withIdentifier: "aDetallePase", sender: pase)
        case "RECHAZADO":
            avisar(titulo: "Invitación rechazada", mensaje: pase.motivoRechazo ?? "Sin motivo registrado.")
        case "PENDIENTE":
            avisar(titulo: "Pendiente de aprobación",
                   mensaje: "Administración aún no la revisa. Desliza a la izquierda si quieres anularla.")
        default:
            break
        }
    }

    /// Solo un pase pendiente se puede anular (regla 6.5.5).
    override func tableView(_ tableView: UITableView,
                            trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let pase = pases[indexPath.row]
        guard pase.estado == "PENDIENTE" else { return nil }
        let anular = UIContextualAction(style: .destructive, title: "Anular") { [weak self] _, _, terminar in
            self?.confirmarAnulacion(pase)
            terminar(true)
        }
        return UISwipeActionsConfiguration(actions: [anular])
    }

    private func confirmarAnulacion(_ pase: Pase) {
        let alerta = UIAlertController(title: "Anular invitación",
                                       message: "¿Anular la invitación de \(pase.nombreCompleto) para el \(pase.fechaVisitaParaMostrar)?",
                                       preferredStyle: .alert)
        alerta.addAction(UIAlertAction(title: "No", style: .cancel))
        alerta.addAction(UIAlertAction(title: "Anular", style: .destructive) { [weak self] _ in
            Task { await self?.anular(pase) }
        })
        present(alerta, animated: true)
    }

    private func anular(_ pase: Pase) async {
        do {
            _ = try await APIClient.shared.anularPase(id: pase.id)
            await cargar()
        } catch {
            mostrarError(error)
        }
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let detalle = segue.destination as? DetallePaseViewController, let pase = sender as? Pase {
            detalle.pase = pase
        }
    }

    // MARK: - Apoyo

    private func textoEstado(_ pase: Pase) -> (String, UIColor) {
        switch pase.estado {
        case "PENDIENTE": return ("Pendiente", .systemOrange)
        case "APROBADO":
            return pase.qr?.usado == true ? ("Aprobado · ya ingresó", .secondaryLabel) : ("Aprobado", .systemGreen)
        case "RECHAZADO": return ("Rechazado", .systemRed)
        case "ANULADO": return ("Anulado", .secondaryLabel)
        default: return (pase.estado.capitalized, .secondaryLabel)
        }
    }

    private func avisar(titulo: String, mensaje: String, alAceptar: (() -> Void)? = nil) {
        let alerta = UIAlertController(title: titulo, message: mensaje, preferredStyle: .alert)
        alerta.addAction(UIAlertAction(title: "Aceptar", style: .default) { _ in alAceptar?() })
        present(alerta, animated: true)
    }

    private func mostrarError(_ error: Error) {
        let cierra = (error as? APIError)?.cierraSesion == true
        avisar(titulo: "No se pudieron cargar las invitaciones", mensaje: error.localizedDescription) { [weak self] in
            guard cierra else { return }
            // Cuenta desactivada o vencida durante la sesión (regla 6.1.5).
            Persistencia.borrarTodo()
            try? Auth.auth().signOut()
            self?.navigationController?.dismiss(animated: true)
        }
    }
}
