import UIKit
import FirebaseAuth
import FirebaseFirestore

class LoginViewController: UIViewController {

    
    @IBOutlet weak var txtCorreo: UITextField!
    
    @IBOutlet weak var txtContraseña: UITextField!
    
    @IBOutlet weak var lblMensaje: UILabel!
    
    
    override func viewDidLoad() {
        super.viewDidLoad()

        lblMensaje.text = ""
        lblMensaje.isHidden = true
    }
    
    private func mostrarError(_ texto: String){
        lblMensaje.text = texto
        lblMensaje.isHidden = false
    }

    @IBAction func btnIngresar(_ sender: UIButton) {
        view.endEditing(true)
        
        let correo = txtCorreo.text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let contraseña = txtContraseña.text ?? ""
        
        guard !correo.isEmpty, !contraseña.isEmpty else{
            mostrarError("Ingresa tu correo y contraseña.")
            return
        }
        
        guard correo.contains("@") else{
            mostrarError("El formato del correo no es correcto.")
            return
        }
        
        lblMensaje.isHidden = true
        
        Auth.auth().signIn(withEmail: correo, password: contraseña){[weak self] authResult, error in
            guard let self = self else { return }
            
            if let error = error {
                self.mostrarError("Error de acceso: \(error.localizedDescription)")
                return
            }
            
            guard let uid = authResult?.user.uid else { return }
            
            Firestore.firestore().collection("usuarios").document(uid).getDocument() { snapshot, error in
                if let error = error {
                    self.mostrarError("Error al leer perfil: \(error.localizedDescription)")
                    return
                }
                
                if let data = snapshot?.data(), let rol = data["rol"] as? String{
                    let estado = data["estado"] as? String ?? "activo"
                    guard estado == "activo" else{                        self.mostrarError("Tu cuenta esta inactiva. Contacta a administración.")
                        return
                    }
                    
                    DispatchQueue.main.async{
                        if rol == "miembro"{
                            self.txtContraseña.text = ""
                            let storyboard = UIStoryboard(name: "Main", bundle: nil)
                            let carnetNavVC = storyboard.instantiateViewController(withIdentifier: "CarnetNavVC")
                            carnetNavVC.modalPresentationStyle = .fullScreen
                            self.present(carnetNavVC, animated: true)
                        }else{
                            self.mostrarError("Rol '\(rol)' valido.")
                        }
                    }
                    
                    
                    
                }else{
                    self.mostrarError("El usuario no tiene un perfil asignado.")
                }
            }
        }
    }
    
    //metodo propio de UIViewController
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?){
        //ocualta el teclado al pulsar un espacio vacio de la pantalla
        view.endEditing(true)
    }
    
}
