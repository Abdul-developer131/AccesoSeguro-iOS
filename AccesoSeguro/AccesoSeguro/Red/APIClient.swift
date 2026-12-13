import Foundation
import FirebaseAuth

nonisolated enum APIConfig {
    // Para usar el backend local: http://localhost:8080
    static let baseURL = URL(string: "https://backend-production-314049fe.up.railway.app")!
}

nonisolated enum APIError: LocalizedError {
    case sinSesion
    case sinConexion
    case noAutorizado
    case servidor(status: Int, codigo: String, mensaje: String)
    case respuestaInvalida

    var errorDescription: String? {
        switch self {
        case .sinSesion, .noAutorizado:
            return "Tu sesión no es válida. Vuelve a iniciar sesión."
        case .sinConexion:
            return "No se pudo conectar con el servidor."
        case .servidor(_, _, let mensaje):
            return mensaje
        case .respuestaInvalida:
            return "El servidor respondió algo inesperado."
        }
    }

    var cierraSesion: Bool {
        switch self {
        case .sinSesion, .noAutorizado:
            return true
        case .servidor(let status, _, _):
            return status == 403
        case .sinConexion, .respuestaInvalida:
            return false
        }
    }
}

final class APIClient {
    static let shared = APIClient()

    private let session: URLSession
    private let decoder: JSONDecoder
    private let encoder = JSONEncoder()

    private init() {
        // Sin caché en disco: las respuestas y las fotos viven solo en memoria.
        let configuracion = URLSessionConfiguration.ephemeral
        configuracion.timeoutIntervalForRequest = 15
        session = URLSession(configuration: configuracion)

        decoder = JSONDecoder()
        // La API envía los instantes con 3 decimales y Z.
        decoder.dateDecodingStrategy = .custom { decoder in
            let texto = try decoder.singleValueContainer().decode(String.self)
            let formato = ISO8601DateFormatter()
            formato.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            guard let fecha = formato.date(from: texto) else {
                throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath,
                                                        debugDescription: "Fecha inválida: \(texto)"))
            }
            return fecha
        }
    }

    func perfil() async throws -> Perfil {
        try await enviar("GET", "api/me")
    }

    func misAccesos() async throws -> [AccesoPropio] {
        try await enviar("GET", "api/me/accesos")
    }

    func miFoto() async throws -> Data {
        try await pedir("GET", "api/me/foto")
    }

    func generarQR() async throws -> CodigoQR {
        try await enviar("POST", "api/qr")
    }

    func validar(token: String) async throws -> Validacion {
        try await enviar("POST", "api/accesos/validar", cuerpo: SolicitudToken(token: token))
    }

    func turno() async throws -> [LecturaTurno] {
        try await enviar("GET", "api/accesos/turno")
    }

    func confirmar(token: String) async throws -> Decision {
        try await enviar("POST", "api/accesos/confirmar", cuerpo: SolicitudToken(token: token))
    }

    func rechazar(token: String, observacion: String?) async throws -> Decision {
        try await enviar("POST", "api/accesos/rechazar",
                         cuerpo: SolicitudRechazo(token: token, observacion: observacion))
    }

    func pases() async throws -> [Pase] {
        try await enviar("GET", "api/pases")
    }

    func solicitarPase(_ solicitud: SolicitudPase) async throws -> Pase {
        try await enviar("POST", "api/pases", cuerpo: solicitud)
    }

    func anularPase(id: Int) async throws -> Pase {
        try await enviar("POST", "api/pases/\(id)/anular")
    }

    private func enviar<T: Decodable>(_ metodo: String, _ ruta: String,
                                      cuerpo: (any Encodable)? = nil) async throws -> T {
        let datos = try await pedir(metodo, ruta, cuerpo: cuerpo)
        do {
            return try decoder.decode(T.self, from: datos)
        } catch {
            print("No se pudo leer la respuesta de \(ruta): \(error)")
            throw APIError.respuestaInvalida
        }
    }

    private func pedir(_ metodo: String, _ ruta: String,
                       cuerpo: (any Encodable)? = nil) async throws -> Data {
        var solicitud = URLRequest(url: APIConfig.baseURL.appending(path: ruta))
        solicitud.httpMethod = metodo
        solicitud.setValue("Bearer \(try await tokenDeSesion())", forHTTPHeaderField: "Authorization")
        if let cuerpo {
            solicitud.setValue("application/json", forHTTPHeaderField: "Content-Type")
            solicitud.httpBody = try encoder.encode(cuerpo)
        }

        let datos: Data
        let respuesta: URLResponse
        do {
            (datos, respuesta) = try await session.data(for: solicitud)
        } catch {
            throw APIError.sinConexion
        }

        guard let http = respuesta as? HTTPURLResponse else {
            throw APIError.respuestaInvalida
        }
        switch http.statusCode {
        case 200..<300:
            return datos
        case 401:
            throw APIError.noAutorizado
        default:
            if let error = try? decoder.decode(ErrorRespuesta.self, from: datos) {
                throw APIError.servidor(status: http.statusCode, codigo: error.codigo, mensaje: error.mensaje)
            }
            throw APIError.respuestaInvalida
        }
    }

    private func tokenDeSesion() async throws -> String {
        guard let usuario = Auth.auth().currentUser else {
            throw APIError.sinSesion
        }
        do {
            return try await usuario.getIDToken()
        } catch {
            throw APIError.sinConexion
        }
    }
}

nonisolated private struct SolicitudToken: Encodable {
    let token: String
}

nonisolated private struct SolicitudRechazo: Encodable {
    let token: String
    let observacion: String?
}
