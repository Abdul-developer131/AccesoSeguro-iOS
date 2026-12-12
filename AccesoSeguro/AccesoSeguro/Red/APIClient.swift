import Foundation
import FirebaseAuth

/// Dirección de la API. El simulador comparte la red de la Mac, así que
/// localhost es el backend que corre en la misma Mac (README, paso 3).
nonisolated enum APIConfig {
    static let baseURL = URL(string: "http://localhost:8080")!
}

/// Errores que la app muestra al usuario. nonisolated: un Error debe poder
/// pasar entre hilos (Sendable), así que no se ata al hilo principal.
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

    /// La cuenta no puede seguir usando la app (sin sesión, no registrada,
    /// inactiva o vencida): hay que cerrar la sesión (regla 6.1.5).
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

/// Acceso a la API REST propia (sección 10.1). Todas las peticiones llevan el
/// ID token de Firebase en la cabecera Authorization.
final class APIClient {

    static let shared = APIClient()

    private let session: URLSession
    private let decoder: JSONDecoder
    private let encoder = JSONEncoder()

    private init() {
        // ephemeral: sin caché en disco; las respuestas (y las fotos) viven solo en memoria (sección 8.2).
        let configuracion = URLSessionConfiguration.ephemeral
        configuracion.timeoutIntervalForRequest = 15
        session = URLSession(configuration: configuracion)

        // La API envía los instantes como "2026-12-03T07:30:20.127Z" (siempre con 3 decimales).
        decoder = JSONDecoder()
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

    // MARK: - Endpoints

    /// Perfil del usuario de la sesión. Responde 403 si la cuenta no está registrada,
    /// está inactiva o vencida.
    func perfil() async throws -> Perfil {
        try await enviar("GET", "api/me")
    }

    /// "Mis accesos": los últimos 50 ingresos y denegaciones de la cuenta (solo miembros).
    func misAccesos() async throws -> [AccesoPropio] {
        try await enviar("GET", "api/me/accesos")
    }

    /// "Mi perfil": la miniatura JPEG de la foto propia, la misma que ve el portero (solo miembros).
    /// Llega como imagen, no como JSON; vive solo en memoria.
    func miFoto() async throws -> Data {
        try await pedir("GET", "api/me/foto")
    }

    /// Emite un QR nuevo (solo miembros).
    func generarQR() async throws -> CodigoQR {
        try await enviar("POST", "api/qr")
    }

    /// El portero valida el texto leído del QR (no lo consume).
    func validar(token: String) async throws -> Validacion {
        try await enviar("POST", "api/accesos/validar", cuerpo: SolicitudToken(token: token))
    }

    /// "Mi turno": las lecturas del portero de hoy (hora de Lima), de la más reciente a la más antigua.
    func turno() async throws -> [LecturaTurno] {
        try await enviar("GET", "api/accesos/turno")
    }

    /// El portero confirma que la persona coincide con la foto: registra el ingreso.
    func confirmar(token: String) async throws -> Decision {
        try await enviar("POST", "api/accesos/confirmar", cuerpo: SolicitudToken(token: token))
    }

    /// El portero rechaza por suplantación, con una observación opcional.
    func rechazar(token: String, observacion: String?) async throws -> Decision {
        try await enviar("POST", "api/accesos/rechazar",
                         cuerpo: SolicitudRechazo(token: token, observacion: observacion))
    }

    /// "Mis invitaciones": los pases del miembro, con el QR de los aprobados.
    func pases() async throws -> [Pase] {
        try await enviar("GET", "api/pases")
    }

    /// Invita a un visitante; el pase queda pendiente de aprobación.
    func solicitarPase(_ solicitud: SolicitudPase) async throws -> Pase {
        try await enviar("POST", "api/pases", cuerpo: solicitud)
    }

    /// Anula un pase pendiente propio.
    func anularPase(id: Int) async throws -> Pase {
        try await enviar("POST", "api/pases/\(id)/anular")
    }

    // MARK: - Petición genérica

    /// Petición cuya respuesta es JSON: la convierte al tipo esperado.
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

    /// Hace la petición y devuelve el cuerpo tal cual si la respuesta es 2xx; si no, lanza el APIError.
    private func pedir(_ metodo: String, _ ruta: String,
                       cuerpo: (any Encodable)? = nil) async throws -> Data {
        var solicitud = URLRequest(url: APIConfig.baseURL.appending(path: ruta))
        solicitud.httpMethod = metodo
        solicitud.setValue("Bearer \(try await tokenDeSesion())", forHTTPHeaderField: "Authorization")
        if let cuerpo {
            solicitud.setValue("application/json", forHTTPHeaderField: "Content-Type")
            solicitud.httpBody = try encoder.encode(cuerpo)
        }

        // URLSession hace la petición fuera del hilo principal; la pantalla no se congela.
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

    /// ID token de Firebase del usuario actual. El SDK lo renueva solo cuando vence (dura 1 hora).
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

// Cuerpos de las peticiones
nonisolated private struct SolicitudToken: Encodable {
    let token: String
}

nonisolated private struct SolicitudRechazo: Encodable {
    let token: String
    let observacion: String?
}
