//
//  AppDelegate.swift
//  AccesoSeguro
//
//  Created by Abdul on 27/11/26.
//

import UIKit
import CoreData
import FirebaseCore
import UserNotifications

@main
class AppDelegate: UIResponder, UIApplicationDelegate {



    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        FirebaseApp.configure()
        // Para que el aviso de vencimiento se vea también con la app abierta (sección 8.5).
        UNUserNotificationCenter.current().delegate = self
        return true
    }

    // MARK: UISceneSession Lifecycle

    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        // Called when a new scene session is being created.
        // Use this method to select a configuration to create the new scene with.
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    func application(_ application: UIApplication, didDiscardSceneSessions sceneSessions: Set<UISceneSession>) {
        // Called when the user discards a scene session.
        // If any sessions were discarded while the application was not running, this will be called shortly after application:didFinishLaunchingWithOptions.
        // Use this method to release any resources that were specific to the discarded scenes, as they will not return.
    }

    // MARK: - Core Data stack

    lazy var persistentContainer: NSPersistentContainer = {
        let container = NSPersistentContainer(name: "AccesoSeguro")
        container.loadPersistentStores { descripcion, error in
            guard error != nil, let url = descripcion.url else { return }
            // Todo lo guardado es caché que se vuelve a obtener de la API (sección 8.3), salvo
            // el turno en curso. Si el archivo no se puede abrir (p. ej. es de una versión
            // anterior del modelo), se borra y se crea de nuevo en lugar de cerrar la app.
            print("Core Data: se recrea la base local: \(error!)")
            try? container.persistentStoreCoordinator.destroyPersistentStore(at: url, type: .sqlite)
            container.loadPersistentStores { _, error in
                if let error {
                    fatalError("No se pudo crear la base local: \(error)")
                }
            }
        }
        return container
    }()

    // MARK: - Core Data Saving support

    func saveContext () {
        let context = persistentContainer.viewContext
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                // Replace this implementation with code to handle the error appropriately.
                // fatalError() causes the application to generate a crash log and terminate. You should not use this function in a shipping application, although it may be useful during development.
                let nserror = error as NSError
                fatalError("Unresolved error \(nserror), \(nserror.userInfo)")
            }
        }
    }

}

// MARK: - Notificaciones locales

extension AppDelegate: UNUserNotificationCenterDelegate {

    /// Sin esto iOS solo muestra el aviso con la app en segundo plano.
    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async
        -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}
