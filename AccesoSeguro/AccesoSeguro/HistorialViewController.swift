import UIKit
import FirebaseAuth
import FirebaseFirestore

struct RegistroAcceso {
    let fecha: Date
    let resultado: String
}

class HistorialViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    @IBOutlet weak var tblHistorial: UITableView!

    private var registros: [RegistroAcceso] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Historial de Ingresos"
        tblHistorial.dataSource = self
        tblHistorial.delegate = self
        cargarHistorial()
    }

    private func cargarHistorial() {
        guard let uid = Auth.auth().currentUser?.uid else {
            navigationController?.popViewController(animated: true)
            return
        }

        Firestore.firestore().collection("accesos")
            .whereField("uidMiembro", isEqualTo: uid)
            .getDocuments { [weak self] snapshot, error in
                guard let self = self else { return }

                if let error = error {
                    print("Error al cargar historial: \(error.localizedDescription)")
                    return
                }

                let documentos = snapshot?.documents ?? []
                var listaTemporal: [RegistroAcceso] = []

                for doc in documentos {
                    let data = doc.data()
                    let timestamp = data["fecha"] as? Timestamp
                    let fecha = timestamp?.dateValue() ?? Date()
                    let resultado = data["resultado"] as? String ?? "permitido"
                    listaTemporal.append(RegistroAcceso(fecha: fecha, resultado: resultado))
                }

                // Ordenar del ingreso más reciente al más antiguo
                self.registros = listaTemporal.sorted { $0.fecha > $1.fecha }

                DispatchQueue.main.async {
                    self.actualizarEstadoVacio()
                    self.tblHistorial.reloadData()
                }
            }
    }

    private func actualizarEstadoVacio() {
        if registros.isEmpty {
            let lblVacio = UILabel()
            lblVacio.text = "Aún no tienes ingresos registrados."
            lblVacio.textColor = .secondaryLabel
            lblVacio.textAlignment = .center
            tblHistorial.backgroundView = lblVacio
        } else {
            tblHistorial.backgroundView = nil
        }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return registros.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "CeldaAcceso", for: indexPath)
        let item = registros[indexPath.row]

        let formatter = DateFormatter()
        formatter.dateFormat = "dd/MM/yyyy • HH:mm:ss"

        let permitido = item.resultado.lowercased() == "permitido"
        cell.textLabel?.text = permitido ? "Ingreso Permitido" : "Ingreso Denegado"
        cell.textLabel?.textColor = permitido ? .systemGreen : .systemRed
        cell.detailTextLabel?.text = formatter.string(from: item.fecha)
        cell.selectionStyle = .none

        return cell
    }
}

