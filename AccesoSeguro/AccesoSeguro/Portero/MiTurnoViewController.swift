import UIKit

final class MiTurnoViewController: UITableViewController {
    var portero = ""

    private var registros: [RegistroTurno] = []
    private var sinConexion: String?

    private let hora: DateFormatter = {
        let formato = DateFormatter()
        formato.locale = Locale(identifier: "es_PE")
        formato.dateFormat = "HH:mm"
        return formato
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        refreshControl = UIRefreshControl()
        refreshControl?.addTarget(self, action: #selector(recargar), for: .valueChanged)
        // Ícono en código: el storyboard avisaría que richtext.page no existe antes de iOS 18.
        navigationItem.rightBarButtonItem?.image = UIImage(systemName: "richtext.page")
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        mostrarGuardados()
        Task { await actualizar() }
    }

    @objc private func recargar() {
        Task { await actualizar() }
    }

    private func actualizar() async {
        defer { refreshControl?.endRefreshing() }
        do {
            let lecturas = try await APIClient.shared.turno()
            Persistencia.guardar(turno: lecturas)
            sinConexion = nil
        } catch {
            sinConexion = error.localizedDescription
        }
        mostrarGuardados()
    }

    private func mostrarGuardados() {
        registros = Persistencia.turno()
        tableView.reloadData()
        title = sinConexion != nil && !registros.isEmpty ? "Mi turno (guardado)" : "Mi turno"
        if registros.isEmpty {
            let etiqueta = UILabel()
            etiqueta.text = sinConexion ?? "Aún no hay lecturas en este turno."
            etiqueta.numberOfLines = 0
            etiqueta.textColor = .secondaryLabel
            etiqueta.textAlignment = .center
            tableView.backgroundView = etiqueta
        } else {
            tableView.backgroundView = nil
        }
    }

    override func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        registros.isEmpty ? nil : ReporteTurno.resumenCorto(registros)
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        registros.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let celda = tableView.dequeueReusableCell(withIdentifier: "CeldaTurno", for: indexPath)
        let registro = registros[indexPath.row]
        celda.textLabel?.text = registro.persona
        var detalle = "\(hora.string(from: registro.registradoEn)) · \(textoResultado(registro.resultado))"
        if let observacion = registro.observacion, !observacion.isEmpty {
            detalle += " · \(observacion)"
        }
        celda.detailTextLabel?.text = detalle
        celda.detailTextLabel?.textColor = registro.resultado == "INGRESO" ? .systemGreen : .systemRed
        return celda
    }

    @IBAction func exportarPDF(_ sender: UIBarButtonItem) {
        guard !registros.isEmpty else {
            let alerta = UIAlertController(title: "Sin lecturas", message: "Todavía no hay nada que exportar.",
                                           preferredStyle: .alert)
            alerta.addAction(UIAlertAction(title: "Aceptar", style: .default))
            present(alerta, animated: true)
            return
        }
        do {
            let archivo = try ReporteTurno.generar(portero: portero, registros: registros)
            let menu = UIActivityViewController(activityItems: [archivo], applicationActivities: nil)
            menu.popoverPresentationController?.barButtonItem = sender
            present(menu, animated: true)
        } catch {
            let alerta = UIAlertController(title: "No se pudo crear el PDF",
                                           message: "Intenta de nuevo. Si el problema sigue, reinicia la app.",
                                           preferredStyle: .alert)
            alerta.addAction(UIAlertAction(title: "Aceptar", style: .default))
            present(alerta, animated: true)
        }
    }
}
