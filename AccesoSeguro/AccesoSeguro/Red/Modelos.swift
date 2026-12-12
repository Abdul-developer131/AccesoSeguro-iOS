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

    var vigenciaParaMostrar: String { fechaParaMostrar(fechaFinVigencia) }
}

/// "2027-01-31" -> "31/01/2027". Las fechas sin hora de la API se trabajan como
/// texto y no con Date, para que la zona horaria no mueva el día.
nonisolated func fechaParaMostrar(_ texto: String) -> String {
    let partes = texto.split(separator: "-")
    guard partes.count == 3 else { return texto }
    return "\(partes[2])/\(partes[1])/\(partes[0])"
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

/// GET /api/me/accesos ("Mis accesos")
nonisolated struct AccesoPropio: Decodable {
    let id: Int
    let registradoEn: Date
    /// INGRESO o el motivo de la denegación (QR_VENCIDO, SUPLANTACION...).
    let resultado: String
    let portero: String
}

/// GET /api/accesos/turno ("Mi turno" del portero): una lectura de hoy.
nonisolated struct LecturaTurno: Decodable {
    let id: Int
    let registradoEn: Date
    let persona: String            // titular, visitante o "QR no reconocido"
    let detalle: String?           // rol y código, o documento del visitante
    /// INGRESO o el motivo (SUPLANTACION, QR_USADO, QR_INVALIDO...).
    let resultado: String
    let observacion: String?
    let esVisitante: Bool
}

/// POST /api/accesos/validar. Siempre llega con 200: VALIDADO o DENEGADO.
nonisolated struct Validacion: Decodable {
    let resultado: String         // VALIDADO o DENEGADO
    let tipo: String?             // solo VALIDADO: MIEMBRO o VISITANTE
    let motivo: String?           // solo DENEGADO: QR_INVALIDO, QR_VENCIDO, QR_USADO...
    let mensaje: String?          // solo DENEGADO
    let titular: Titular?         // solo VALIDADO de un miembro
    let visitante: Visitante?     // solo VALIDADO de un pase de visitante (sin foto)
    let fotoMiniatura: String?    // solo VALIDADO: JPEG en Base64
    let ultimoIngreso: Date?      // solo VALIDADO, si la cuenta ya entró antes
    /// Solo VALIDADO de un miembro: rechazo por suplantación en las últimas 24 h (alerta, no bloquea).
    let ultimaSuplantacion: Date?
    let confirmarAntesDe: Date?   // solo VALIDADO

    var fueValidado: Bool { resultado == "VALIDADO" }

    var esVisitante: Bool { tipo == "VISITANTE" }

    /// Bytes de la foto; la pantalla la muestra con UIImage(data:). Vive solo en memoria.
    var datosFoto: Data? { fotoMiniatura.flatMap { Data(base64Encoded: $0) } }
}

nonisolated struct Titular: Decodable {
    let nombres: String
    let apellidos: String
    let rol: String
    let codigoInstitucional: String?
}

/// Nombre corto del tipo de documento para mostrar: "DNI", "C.E." o "Pasaporte".
nonisolated func nombreTipoDocumento(_ tipo: String) -> String {
    switch tipo {
    case "CARNE_EXTRANJERIA": return "C.E."
    case "PASAPORTE": return "Pasaporte"
    default: return tipo
    }
}

/// Datos de un pase de visitante al validarlo (sección 6.5). El portero los
/// compara con el DNI físico: el visitante no tiene foto en el sistema.
nonisolated struct Visitante: Decodable {
    let nombres: String
    let apellidos: String
    let tipoDocumento: String     // DNI, CARNE_EXTRANJERIA o PASAPORTE
    let numeroDocumento: String
    let empresa: String?          // solo visitantes externos
    let motivo: String
    /// Quien invitó (miembro) o registró al externo (administrador).
    let responsable: Titular
}

/// GET /api/pases ("Mis invitaciones"), POST /api/pases y POST /api/pases/{id}/anular
nonisolated struct Pase: Decodable {
    let id: Int
    let nombres: String
    let apellidos: String
    let tipoDocumento: String
    let numeroDocumento: String
    let motivo: String
    let fechaVisita: String       // "2026-12-09": día de Lima, sin hora
    let estado: String            // PENDIENTE, APROBADO, RECHAZADO o ANULADO
    let motivoRechazo: String?    // solo RECHAZADO
    let registradoEn: Date
    let qr: PaseQR?               // solo APROBADO

    var nombreCompleto: String { "\(nombres) \(apellidos)" }
    var fechaVisitaParaMostrar: String { fechaParaMostrar(fechaVisita) }
}

nonisolated struct PaseQR: Decodable {
    let token: String
    let venceEn: Date
    /// true si ya pasó por la puerta (el QR es de un solo uso).
    let usado: Bool
}

/// Cuerpo de POST /api/pases
nonisolated struct SolicitudPase: Encodable {
    let nombres: String
    let apellidos: String
    let tipoDocumentoId: Int      // 1 DNI, 2 carné de extranjería, 3 pasaporte
    let numeroDocumento: String
    let motivo: String
    let fechaVisita: String       // "aaaa-mm-dd"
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
