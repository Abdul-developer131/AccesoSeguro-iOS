import Foundation
import UserNotifications

enum AvisoVencimiento {
    private static let identificador = "aviso-vencimiento"
    static let diasDeAnticipacion = 7
    private static let claveAvisoInmediato = "avisoVencimientoInmediato"

    private static var calendarioLima: Calendar {
        var calendario = Calendar(identifier: .gregorian)
        calendario.timeZone = TimeZone(identifier: "America/Lima")!
        return calendario
    }

    // 7 días antes a las 9:00 de Lima; si ya pasó, un minuto después y una sola vez.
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
            guard UserDefaults.standard.string(forKey: claveAvisoInmediato) != clave else { return }
            UserDefaults.standard.set(clave, forKey: claveAvisoInmediato)
            espera = 60
        }

        let centro = UNUserNotificationCenter.current()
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

    static func diasParaVencer(_ perfil: Perfil) -> Int? {
        let calendario = calendarioLima
        let partes = perfil.fechaFinVigencia.split(separator: "-").compactMap { Int($0) }
        guard partes.count == 3,
              let ultimoDia = calendario.date(from: DateComponents(year: partes[0], month: partes[1], day: partes[2]))
        else { return nil }
        let hoy = calendario.startOfDay(for: Date())
        return calendario.dateComponents([.day], from: hoy, to: ultimoDia).day
    }

    static func cancelar() {
        let centro = UNUserNotificationCenter.current()
        centro.removeAllPendingNotificationRequests()
        centro.removeAllDeliveredNotifications()
        UserDefaults.standard.removeObject(forKey: claveAvisoInmediato)
    }
}
