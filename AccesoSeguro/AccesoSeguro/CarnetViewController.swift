import UIKit
import FirebaseAuth
import FirebaseFirestore
import CoreImage

class CarnetViewController: UIViewController {

    
    @IBOutlet weak var lblNombre: UILabel!
    
    @IBOutlet weak var lblEstado: UILabel!
    
    @IBOutlet weak var imgQR: UIImageView!
    
    @IBOutlet weak var lblVigencia: UILabel!
    
    private var timerQR: Timer?
    private var uidUsuario: String = ""
    
    
    override func viewDidLoad() {
        super.viewDidLoad()
        cargarPerfilUsuario()
    }
    
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        timerQR?.invalidate()
    }
    
    private func cargarPerfilUsuario(){
        guard let user = Auth.auth().currentUser else{
            dismiss(animated: true)
            return
        }
        
        uidUsuario = user.uid
        
        Firestore.firestore().collection("usuarios").document(uidUsuario).getDocument{ [weak self] snapshot, error in
            guard let self = self else { return }
            
            if let error = error {
                self.lblNombre.text = "Error al cargar"
                self.lblVigencia.text = error.localizedDescription
                return
            }
            
            guard let data = snapshot?.data() else {
                self.lblNombre.text = "Perfil no encontrado"
                return
            }
            
            let nombre = data["nombre"] as? String ?? "Usuario"
            let rol = (data["rol"] as? String ?? "miembro").uppercased()
            let estado = (data["estado"] as? String ?? "activo").uppercased()
            
            DispatchQueue.main.async {
                self.lblNombre.text = nombre
                self.lblEstado.text = "\(rol) - \(estado)"
                self.lblEstado.textColor = (estado == "ACTIVO") ? .systemGreen : .systemRed
                
                if estado == "ACTIVO"{
                    self.actualizarQR()
                    self.iniciarRotacionQR()
                }else{
                    self.lblVigencia.text = "Acceso bloqueado por estado inactivo"
                }
            }
        }
    }
    
    private func iniciarRotacionQR(){
        timerQR?.invalidate()
        timerQR = Timer.scheduledTimer(withTimeInterval: 30.0, repeats: true) { [weak self] _ in self?.actualizarQR()}
    }
    
    private func actualizarQR(){
        let timestamp = Int(Date().timeIntervalSince1970)
        let contenidoQR = "\(uidUsuario)|\(timestamp)"
        
        imgQR.image = generarImagenQR(texto: contenidoQR)
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        lblVigencia.text = "Codigo actualizado \(formatter.string(from: Date()))"
    }
    
    private func generarImagenQR(texto: String) -> UIImage?{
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
    
    @IBAction func btnCerrarSesion(_ sender: UIButton) {
        timerQR?.invalidate()
        do{
            try Auth.auth().signOut()
            dismiss(animated: true)
        }catch{
            print("\(error.localizedDescription)")
        }
    }
    
}
