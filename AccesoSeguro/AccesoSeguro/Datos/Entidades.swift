import CoreData

// Entidades de Core Data (sección 8.3). El modelo está en AccesoSeguro.xcdatamodeld
// con "Codegen: Manual/None": las clases se escriben aquí para controlar sus nombres.
// Se llaman "...Guardado" para no chocar con los modelos de la API (Perfil, etc.).
// "nonisolated", igual que NSManagedObject: este proyecto aísla todo al hilo
// principal por defecto, y una subclase no puede tener otro aislamiento que su clase base.
// En la práctica solo se usan en el hilo principal (Persistencia usa el viewContext).

/// Perfil del miembro en caché: el carnet lo muestra al instante, antes de que responda la API.
@objc(PerfilGuardado)
nonisolated final class PerfilGuardado: NSManagedObject {
    @NSManaged var id: Int32
    @NSManaged var nombres: String
    @NSManaged var apellidos: String
    @NSManaged var correo: String
    @NSManaged var codigoInstitucional: String?
    @NSManaged var rol: String
    @NSManaged var fechaFinVigencia: String
}

/// Un evento de "Mis accesos" en caché: se puede consultar sin conexión (solo lectura).
@objc(AccesoGuardado)
nonisolated final class AccesoGuardado: NSManagedObject {
    @NSManaged var id: Int64
    @NSManaged var registradoEn: Date
    /// INGRESO o el motivo de la denegación (QR_VENCIDO, SUPLANTACION...).
    @NSManaged var resultado: String
    @NSManaged var portero: String?
}

/// Una lectura del portero durante su turno: base de "Mi turno" y del PDF.
@objc(RegistroTurno)
nonisolated final class RegistroTurno: NSManagedObject {
    @NSManaged var registradoEn: Date
    /// Nombre del titular o del visitante (o "QR no reconocido").
    @NSManaged var persona: String
    /// Rol y código del miembro, o documento del visitante.
    @NSManaged var detalle: String?
    /// INGRESO, SUPLANTACION o el motivo de la denegación automática.
    @NSManaged var resultado: String
    @NSManaged var observacion: String?
    @NSManaged var esVisitante: Bool
}
