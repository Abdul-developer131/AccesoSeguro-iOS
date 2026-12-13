import CoreData
import UIKit

enum Persistencia {
    private static var contexto: NSManagedObjectContext {
        (UIApplication.shared.delegate as! AppDelegate).persistentContainer.viewContext
    }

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

    static func perfilGuardado() -> Perfil? {
        let consulta = NSFetchRequest<PerfilGuardado>(entityName: "PerfilGuardado")
        guard let g = (try? contexto.fetch(consulta))?.first else { return nil }
        return Perfil(id: Int(g.id), nombres: g.nombres, apellidos: g.apellidos, correo: g.correo,
                      codigoInstitucional: g.codigoInstitucional, rol: g.rol, fechaFinVigencia: g.fechaFinVigencia)
    }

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

    static func accesosGuardados() -> [AccesoGuardado] {
        let consulta = NSFetchRequest<AccesoGuardado>(entityName: "AccesoGuardado")
        consulta.sortDescriptors = [NSSortDescriptor(key: "registradoEn", ascending: false)]
        return (try? contexto.fetch(consulta)) ?? []
    }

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

    static func turno() -> [RegistroTurno] {
        let consulta = NSFetchRequest<RegistroTurno>(entityName: "RegistroTurno")
        consulta.sortDescriptors = [NSSortDescriptor(key: "registradoEn", ascending: false)]
        return (try? contexto.fetch(consulta)) ?? []
    }

    // Al cerrar sesión se borra todo lo local: el celular del portero puede ser compartido.
    static func borrarTodo() {
        borrarTodos(PerfilGuardado.self)
        borrarTodos(AccesoGuardado.self)
        borrarTodos(RegistroTurno.self)
        guardarCambios()
        AvisoVencimiento.cancelar()
    }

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
            print("Core Data: no se pudo guardar: \(error)")
            contexto.rollback()
        }
    }
}
