import Foundation

// Modelos de las respuestas de la API (sección 10.1 de la documentación).
//
// "nonisolated": este proyecto aísla todo al hilo principal por defecto
// (ajuste SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor). Estos tipos solo guardan
// datos, así que se marcan nonisolated para decodificarlos desde cualquier hilo.

/// GET /api/me
nonisolated struct Perfil: Decodable {
    let id: Int
    let nombres: String
    let apellidos: String
    let correo: String
    let codigoInstitucional: String?
    let rol: String               // ESTUDIANTE, DOCENTE, PERSONAL, SEGURIDAD o ADMINISTRADOR
    let fechaFinVigencia: String  // "2027-01-31": fecha sin hora

    var nombreCompleto: String { "\(nombres) \(apellidos)" }

    /// Estudiante, docente o personal: los que tienen carnet con QR.
    var esMiembro: Bool { ["ESTUDIANTE", "DOCENTE", "PERSONAL"].contains(rol) }

    var esPortero: Bool { rol == "SEGURIDAD" }

    /// "2027-01-31" -> "31/01/2027". Se trabaja con el texto y no con Date
    /// para que la zona horaria no mueva el día.
    var vigenciaParaMostrar: String {
        let partes = fechaFinVigencia.split(separator: "-")
        guard partes.count == 3 else { return fechaFinVigencia }
        return "\(partes[2])/\(partes[1])/\(partes[0])"
    }
}

/// POST /api/qr
nonisolated struct CodigoQR: Decodable {
    let token: String
    let generadoEn: Date
    let venceEn: Date
    /// La cuenta regresiva se hace con este valor, contado desde que llega la
    /// respuesta, y no comparando venceEn con el reloj del celular (regla 6.2.7).
    let vigenciaSegundos: Int
}

/// POST /api/accesos/validar. Siempre llega con 200: VALIDADO o DENEGADO.
nonisolated struct Validacion: Decodable {
    let resultado: String         // VALIDADO o DENEGADO
    let motivo: String?           // solo DENEGADO: QR_INVALIDO, QR_VENCIDO, QR_USADO...
    let mensaje: String?          // solo DENEGADO
    let titular: Titular?         // solo VALIDADO
    let fotoMiniatura: String?    // solo VALIDADO: JPEG en Base64
    let ultimoIngreso: Date?      // solo VALIDADO, si la cuenta ya entró antes
    let confirmarAntesDe: Date?   // solo VALIDADO

    var fueValidado: Bool { resultado == "VALIDADO" }

    /// Bytes de la foto; la pantalla la muestra con UIImage(data:). Vive solo en memoria.
    var datosFoto: Data? { fotoMiniatura.flatMap { Data(base64Encoded: $0) } }
}

nonisolated struct Titular: Decodable {
    let nombres: String
    let apellidos: String
    let rol: String
    let codigoInstitucional: String?
}

/// POST /api/accesos/confirmar y /api/accesos/rechazar
nonisolated struct Decision: Decodable {
    let resultado: String         // INGRESO o SUPLANTACION
    let registradoEn: Date
    /// true si la decisión ya existía (reintento): no se registró nada nuevo.
    let yaRegistrado: Bool
}

/// Cuerpo de los errores de la API: { "codigo": "...", "mensaje": "..." }
nonisolated struct ErrorRespuesta: Decodable {
    let codigo: String
    let mensaje: String
}
