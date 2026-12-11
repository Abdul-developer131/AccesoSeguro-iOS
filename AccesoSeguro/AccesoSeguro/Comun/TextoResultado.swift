import Foundation

/// Texto para mostrar el resultado de una lectura en la puerta: INGRESO, SUPLANTACION
/// o el motivo de una denegación automática (catálogo MOTIVO_DENEGACION, sección 9.1).
nonisolated func textoResultado(_ codigo: String) -> String {
    switch codigo {
    case "INGRESO": return "Ingreso"
    case "SUPLANTACION": return "Rechazado: no coincide"
    case "QR_INVALIDO": return "Denegado: QR no reconocido"
    case "QR_VENCIDO": return "Denegado: QR vencido"
    case "QR_USADO": return "Denegado: QR ya usado"
    case "CUENTA_INACTIVA": return "Denegado: cuenta inactiva"
    case "VIGENCIA_VENCIDA": return "Denegado: matrícula o contrato vencido"
    case "PASE_FUERA_DE_FECHA": return "Denegado: pase para otro día"
    case "RESPONSABLE_NO_HABILITADO": return "Denegado: pase sin responsable habilitado"
    default: return "Denegado"
    }
}
