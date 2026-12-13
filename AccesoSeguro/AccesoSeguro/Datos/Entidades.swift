import CoreData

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

@objc(AccesoGuardado)
nonisolated final class AccesoGuardado: NSManagedObject {
    @NSManaged var id: Int64
    @NSManaged var registradoEn: Date
    @NSManaged var resultado: String
    @NSManaged var portero: String?
}

@objc(RegistroTurno)
nonisolated final class RegistroTurno: NSManagedObject {
    @NSManaged var registradoEn: Date
    @NSManaged var persona: String
    @NSManaged var detalle: String?
    @NSManaged var resultado: String
    @NSManaged var observacion: String?
    @NSManaged var esVisitante: Bool
}
