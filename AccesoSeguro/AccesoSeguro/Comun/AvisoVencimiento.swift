import Foundation
import UserNotifications

/// Aviso de vencimiento de la vigencia con una notificación local (sección 8.5).
/// No necesita servidor ni la cuenta de pago de Apple, y funciona en el simulador.
enum AvisoVencimiento {

    /// Identificador fijo: programar de nuevo reemplaza el aviso anterior.
    private static let identificador = "aviso-vencimiento"
    static let diasDeAnticipacion = 7
    /// Cuenta y vigencia cuyo aviso inmediato ya se programó, para no repetirlo en cada apertura.
    private static let claveAvisoInmediato = "avisoVencimientoInmediato"

    private static var calendarioLima: Calendar {
        var calendario = Calendar(identifier: .gregorian)
        calendario.timeZone = TimeZone(identifier: "America/Lima")!
        return calendario
    }

    /// Programa el aviso 7 días antes del fin de la vigencia, a las 9:00 de Lima. Si ya estamos
    /// dentro de esos 7 días, lo muestra un minuto después, una sola vez por cuenta y vigencia.
    /// Si la vigencia ya terminó no programa nada (la API tampoco deja entrar).
    static func programar(para perfil: Perfil) async {
        let calendario = calendarioLima
        let partes = perfil.fechaFinVigencia.split(separator: "-").compactMap { Int($0) }
        guard partes.count == 3,
              let ultimoDia = calendario.date(from: DateComponents(year: partes[0], month: partes[1], day: partes[2])),
              let diaDelAviso = calendario.date(byAdding: .day, value: -diasDeAnticipacion, to: ultimoDia),
              let momentoDelAviso = calendario.date(bySettingHour: 9, minute: 0, second: 0, of: diaDelAviso),
              let diaSiguiente = calendario.date(byAdding: .day, value: 1, to: ultimoDia)
        else { return }

        let ahora = Date()
        guard ahora < diaSiguiente else { return }

        let espera: TimeInterval
        if ahora < momentoDelAviso {
            espera = momentoDelAviso.timeIntervalSince(ahora)
        } else {
            let clave = "\(perfil.id)|\(perfil.fechaFinVigencia)"
            // Ya programado para esta cuenta y vigencia: no se repite ni se reemplaza.
            guard UserDefaults.standard.string(forKey: claveAvisoInmediato) != clave else { return }
            UserDefaults.standard.set(clave, forKey: claveAvisoInmediato)
            espera = 60
        }

        let centro = UNUserNotificationCenter.current()
        // La primera vez iOS pregunta al usuario; si no lo permite, no hay aviso.
        guard (try? await centro.requestAuthorization(options: [.alert, .sound])) == true else { return }

        let formato = DateFormatter()
        formato.calendar = calendario
        formato.timeZone = calendario.timeZone
        formato.dateFormat = "dd/MM/yyyy"
        let contrato = perfil.rol == "ESTUDIANTE" ? "matrícula" : "contrato"

        let contenido = UNMutableNotificationContent()
        contenido.title = "Tu \(contrato) vence el \(formato.string(from: ultimoDia))"
        contenido.body = "Desde el \(formato.string(from: diaSiguiente)) ya no podrás ingresar con tu carnet. "
            + "Acércate a administración."
        contenido.sound = .default

        let disparador = UNTimeIntervalNotificationTrigger(timeInterval: espera, repeats: false)
        centro.removePendingNotificationRequests(withIdentifiers: [identificador])
        try? await centro.add(UNNotificationRequest(identifier: identificador, content: contenido, trigger: disparador))
    }

    /// Días que faltan, en hora de Lima, para el último día de la vigencia: 0 si vence hoy,
    /// negativo si ya venció. Nil si la fecha no se puede leer.
    static func diasParaVencer(_ perfil: Perfil) -> Int? {
        let calendario = calendarioLima
        let partes = perfil.fechaFinVigencia.split(separator: "-").compactMap { Int($0) }
        guard partes.count == 3,
              let ultimoDia = calendario.date(from: DateComponents(year: partes[0], month: partes[1], day: partes[2]))
        else { return nil }
        let hoy = calendario.startOfDay(for: Date())
        return calendario.dateComponents([.day], from: hoy, to: ultimoDia).day
    }

    /// Al cerrar sesión: el siguiente usuario del celular no debe recibir avisos de otra cuenta.
    static func cancelar() {
        let centro = UNUserNotificationCenter.current()
        centro.removeAllPendingNotificationRequests()
        centro.removeAllDeliveredNotifications()
        UserDefaults.standard.removeObject(forKey: claveAvisoInmediato)
    }
}
