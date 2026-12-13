import Foundation

nonisolated struct Perfil: Decodable {
    let id: Int
    let nombres: String
    let apellidos: String
    let correo: String
    let codigoInstitucional: String?
    let rol: String
    let fechaFinVigencia: String

    var nombreCompleto: String { "\(nombres) \(apellidos)" }

    var esMiembro: Bool { ["ESTUDIANTE", "DOCENTE", "PERSONAL"].contains(rol) }

    var esPortero: Bool { rol == "SEGURIDAD" }

    var vigenciaParaMostrar: String { fechaParaMostrar(fechaFinVigencia) }
}

nonisolated func fechaParaMostrar(_ texto: String) -> String {
    let partes = texto.split(separator: "-")
    guard partes.count == 3 else { return texto }
    return "\(partes[2])/\(partes[1])/\(partes[0])"
}

nonisolated struct CodigoQR: Decodable {
    let token: String
    let generadoEn: Date
    let venceEn: Date
    let vigenciaSegundos: Int
}

nonisolated struct AccesoPropio: Decodable {
    let id: Int
    let registradoEn: Date
    let resultado: String
    let portero: String
}

nonisolated struct LecturaTurno: Decodable {
    let id: Int
    let registradoEn: Date
    let persona: String
    let detalle: String?
    let resultado: String
    let observacion: String?
    let esVisitante: Bool
}

nonisolated struct Validacion: Decodable {
    let resultado: String
    let tipo: String?
    let motivo: String?
    let mensaje: String?
    let titular: Titular?
    let visitante: Visitante?
    let fotoMiniatura: String?
    let ultimoIngreso: Date?
    let ultimaSuplantacion: Date?
    let confirmarAntesDe: Date?

    var fueValidado: Bool { resultado == "VALIDADO" }

    var esVisitante: Bool { tipo == "VISITANTE" }

    var datosFoto: Data? { fotoMiniatura.flatMap { Data(base64Encoded: $0) } }
}

nonisolated struct Titular: Decodable {
    let nombres: String
    let apellidos: String
    let rol: String
    let codigoInstitucional: String?
}

nonisolated func nombreTipoDocumento(_ tipo: String) -> String {
    switch tipo {
    case "CARNE_EXTRANJERIA": return "C.E."
    case "PASAPORTE": return "Pasaporte"
    default: return tipo
    }
}

nonisolated struct Visitante: Decodable {
    let nombres: String
    let apellidos: String
    let tipoDocumento: String
    let numeroDocumento: String
    let empresa: String?
    let motivo: String
    let responsable: Titular
}

nonisolated struct Pase: Decodable {
    let id: Int
    let nombres: String
    let apellidos: String
    let tipoDocumento: String
    let numeroDocumento: String
    let motivo: String
    let fechaVisita: String
    let estado: String
    let motivoRechazo: String?
    let registradoEn: Date
    let qr: PaseQR?

    var nombreCompleto: String { "\(nombres) \(apellidos)" }
    var fechaVisitaParaMostrar: String { fechaParaMostrar(fechaVisita) }
}

nonisolated struct PaseQR: Decodable {
    let token: String
    let venceEn: Date
    let usado: Bool
}

nonisolated struct SolicitudPase: Encodable {
    let nombres: String
    let apellidos: String
    let tipoDocumentoId: Int
    let numeroDocumento: String
    let motivo: String
    let fechaVisita: String
}

nonisolated struct Decision: Decodable {
    let resultado: String
    let registradoEn: Date
    let yaRegistrado: Bool
}

nonisolated struct ErrorRespuesta: Decodable {
    let codigo: String
    let mensaje: String
}
