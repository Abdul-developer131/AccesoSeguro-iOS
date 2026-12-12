import UIKit

/// Guía inicial del miembro (sección 8.5, tema 12 del sílabo): 3 páginas que se pasan
/// deslizando, con UIPageViewController. Se muestra una vez por cuenta; Mi perfil
/// permite verla de nuevo.
final class GuiaViewController: UIPageViewController, UIPageViewControllerDataSource {

    /// Se llama después de cerrar la guía (Saltar o Empezar).
    var alCerrar: (() -> Void)?

    private let contenido: [(icono: String, titulo: String, texto: String)] = [
        ("qrcode", "Tu carnet digital",
         "Tu QR es de un solo uso y vence en segundos: una captura de pantalla no sirve para entrar."),
        ("faceid", "Desbloquéalo con Face ID",
         "Toca Mostrar QR y confirma que eres tú. Si sales de la app, se vuelve a bloquear. "
            + "En la puerta, el portero compara tu cara con tu foto."),
        ("lock.iphone", "Configura el bloqueo del celular",
         "Sin Face ID ni código configurados la app no muestra el QR, para que nadie más "
            + "pueda usarlo con tu celular."),
    ]

    private lazy var paginas: [PaginaGuiaViewController] = contenido.enumerated().compactMap { indice, pagina in
        guard let vista = storyboard?.instantiateViewController(withIdentifier: "PaginaGuiaVC")
                as? PaginaGuiaViewController else { return nil }
        vista.configurar(icono: pagina.icono, titulo: pagina.titulo, texto: pagina.texto,
                         esUltima: indice == contenido.count - 1) { [weak self] in self?.cerrar() }
        return vista
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        // Colores de los puntos de página que dibuja el propio UIPageViewController.
        let puntos = UIPageControl.appearance(whenContainedInInstancesOf: [GuiaViewController.self])
        puntos.currentPageIndicatorTintColor = .systemBlue
        puntos.pageIndicatorTintColor = .systemGray4
        dataSource = self
        if let primera = paginas.first {
            setViewControllers([primera], direction: .forward, animated: false)
        }
    }

    // MARK: - UIPageViewControllerDataSource

    func pageViewController(_ pageViewController: UIPageViewController,
                            viewControllerBefore viewController: UIViewController) -> UIViewController? {
        guard let indice = paginas.firstIndex(where: { $0 === viewController }), indice > 0 else { return nil }
        return paginas[indice - 1]
    }

    func pageViewController(_ pageViewController: UIPageViewController,
                            viewControllerAfter viewController: UIViewController) -> UIViewController? {
        guard let indice = paginas.firstIndex(where: { $0 === viewController }),
              indice < paginas.count - 1 else { return nil }
        return paginas[indice + 1]
    }

    // Con estos dos métodos el UIPageViewController dibuja los puntos de página.
    func presentationCount(for pageViewController: UIPageViewController) -> Int {
        paginas.count
    }

    func presentationIndex(for pageViewController: UIPageViewController) -> Int {
        0
    }

    private func cerrar() {
        dismiss(animated: true) { [alCerrar] in alCerrar?() }
    }

    // MARK: - Una vez por cuenta

    /// Ids de las cuentas que ya vieron la guía. No se borra al cerrar sesión: si no,
    /// aparecería en cada inicio de sesión.
    private static let claveCuentasQueLaVieron = "guiaVistaPorCuentas"

    static func debeMostrarse(para idCuenta: Int) -> Bool {
        let ids = UserDefaults.standard.array(forKey: claveCuentasQueLaVieron) as? [Int] ?? []
        return !ids.contains(idCuenta)
    }

    static func marcarVista(para idCuenta: Int) {
        var ids = UserDefaults.standard.array(forKey: claveCuentasQueLaVieron) as? [Int] ?? []
        if !ids.contains(idCuenta) {
            ids.append(idCuenta)
            UserDefaults.standard.set(ids, forKey: claveCuentasQueLaVieron)
        }
    }

    /// Abre la guía a pantalla completa sobre la pantalla dada.
    static func presentar(desde pantalla: UIViewController, alCerrar: (() -> Void)? = nil) {
        guard let guia = pantalla.storyboard?.instantiateViewController(withIdentifier: "GuiaVC")
                as? GuiaViewController else {
            alCerrar?()
            return
        }
        guia.alCerrar = alCerrar
        guia.modalPresentationStyle = .fullScreen
        pantalla.present(guia, animated: true)
    }
}
