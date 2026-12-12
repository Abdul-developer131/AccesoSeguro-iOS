import CoreData
import UIKit

/// Acceso a Core Data (sección 8.3). Todo lo guardado se lee:
/// - PerfilGuardado: el carnet abre al instante con los datos del último inicio de sesión.
/// - AccesoGuardado: "Mis accesos" se ve sin conexión.
/// - RegistroTurno: "Mi turno" del portero y su PDF; se ve y se exporta sin conexión.
///
/// Usa el contexto principal: son pocas filas (un perfil, máximo 50 accesos y las
/// lecturas de un turno), así que guardar es inmediato; la red ya corre fuera del hilo principal.
enum Persistencia {

    private static var contexto: NSManagedObjectContext {
        (UIApplication.shared.delegate as! AppDelegate).persistentContainer.viewContext
    }

    // MARK: - Perfil

    /// Reemplaza el perfil guardado por el que devolvió la API.
    static func guardar(perfil: Perfil) {
        borrarTodos(PerfilGuardado.self)
        let guardado = PerfilGuardado(context: contexto)
        guardado.id = Int32(perfil.id)
        guardado.nombres = perfil.nombres
        guardado.apellidos = perfil.apellidos
        guardado.correo = perfil.correo
        guardado.codigoInstitucional = perfil.codigoInstitucional
        guardado.rol = perfil.rol
        guardado.fechaFinVigencia = perfil.fechaFinVigencia
        guardarCambios()
    }

    /// Perfil del último inicio de sesión, o nil si no hay.
    static func perfilGuardado() -> Perfil? {
        let consulta = NSFetchRequest<PerfilGuardado>(entityName: "PerfilGuardado")
        guard let g = (try? contexto.fetch(consulta))?.first else { return nil }
        return Perfil(id: Int(g.id), nombres: g.nombres, apellidos: g.apellidos, correo: g.correo,
                      codigoInstitucional: g.codigoInstitucional, rol: g.rol, fechaFinVigencia: g.fechaFinVigencia)
    }

    // MARK: - Mis accesos

    /// Reemplaza la caché por la lista que devolvió la API (la API es la fuente de verdad).
    static func guardar(accesos: [AccesoPropio]) {
        borrarTodos(AccesoGuardado.self)
        for acceso in accesos {
            let guardado = AccesoGuardado(context: contexto)
            guardado.id = Int64(acceso.id)
            guardado.registradoEn = acceso.registradoEn
            guardado.resultado = acceso.resultado
            guardado.portero = acceso.portero
        }
        guardarCambios()
    }

    /// Accesos guardados, del más reciente al más antiguo.
    static func accesosGuardados() -> [AccesoGuardado] {
        let consulta = NSFetchRequest<AccesoGuardado>(entityName: "AccesoGuardado")
        consulta.sortDescriptors = [NSSortDescriptor(key: "registradoEn", ascending: false)]
        return (try? contexto.fetch(consulta)) ?? []
    }

    // MARK: - Turno del portero

    /// Reemplaza la caché del turno por lo que devolvió la API (el servidor es la fuente de verdad).
    static func guardar(turno lecturas: [LecturaTurno]) {
        borrarTodos(RegistroTurno.self)
        for lectura in lecturas {
            let registro = RegistroTurno(context: contexto)
            registro.registradoEn = lectura.registradoEn
            registro.persona = lectura.persona
            registro.detalle = lectura.detalle
            registro.resultado = lectura.resultado
            registro.observacion = lectura.observacion
            registro.esVisitante = lectura.esVisitante
        }
        guardarCambios()
    }

    /// Lecturas del turno, de la más reciente a la más antigua.
    static func turno() -> [RegistroTurno] {
        let consulta = NSFetchRequest<RegistroTurno>(entityName: "RegistroTurno")
        consulta.sortDescriptors = [NSSortDescriptor(key: "registradoEn", ascending: false)]
        return (try? contexto.fetch(consulta)) ?? []
    }

    // MARK: - Sesión

    /// Al cerrar sesión se borra todo lo local: el celular del portero puede pasar a otro turno (sección 8.3).
    static func borrarTodo() {
        borrarTodos(PerfilGuardado.self)
        borrarTodos(AccesoGuardado.self)
        borrarTodos(RegistroTurno.self)
        guardarCambios()
        AvisoVencimiento.cancelar()
    }

    // MARK: - Apoyo

    private static func borrarTodos<T: NSManagedObject>(_ tipo: T.Type) {
        let consulta = NSFetchRequest<T>(entityName: String(describing: tipo))
        for objeto in (try? contexto.fetch(consulta)) ?? [] {
            contexto.delete(objeto)
        }
    }

    private static func guardarCambios() {
        guard contexto.hasChanges else { return }
        do {
            try contexto.save()
        } catch {
            // La caché no es crítica: si falla, la app sigue con los datos de la API.
            print("Core Data: no se pudo guardar: \(error)")
            contexto.rollback()
        }
    }
}
