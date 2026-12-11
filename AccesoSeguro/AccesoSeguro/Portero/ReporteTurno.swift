import UIKit

/// Reporte del turno del portero en PDF (herramienta nativa, sección 8.4): se dibuja con
/// UIGraphicsPDFRenderer a partir de lo guardado en Core Data (RegistroTurno) y se
/// comparte con el menú de iOS. El archivo se crea en la carpeta temporal de la app.
enum ReporteTurno {

    /// Página A4 en puntos (1 pt = 1/72 de pulgada).
    private static let pagina = CGRect(x: 0, y: 0, width: 595, height: 842)
    private static let margen: CGFloat = 40
    /// Columnas de la tabla: título y ancho (suman el ancho útil, 515 pt).
    private static let columnas: [(titulo: String, ancho: CGFloat)] = [
        ("Hora", 45), ("Persona", 125), ("Detalle", 125), ("Resultado", 110), ("Observación", 110),
    ]

    /// Genera el PDF y devuelve su ubicación. Los registros se listan en orden cronológico.
    static func generar(portero: String, registros: [RegistroTurno]) throws -> URL {
        let ahora = Date()
        let lista = registros.sorted { $0.registradoEn < $1.registradoEn }
        let archivo = FileManager.default.temporaryDirectory
            .appendingPathComponent("Turno-\(formato("yyyy-MM-dd-HHmm").string(from: ahora)).pdf")

        let opciones = UIGraphicsPDFRendererFormat()
        opciones.documentInfo = [
            kCGPDFContextTitle as String: "Reporte de turno",
            kCGPDFContextAuthor as String: portero,
            kCGPDFContextCreator as String: "AccesoSeguro",
        ]
        let lienzo = UIGraphicsPDFRenderer(bounds: pagina, format: opciones)

        try lienzo.writePDF(to: archivo) { contexto in
            contexto.beginPage()
            var y = margen

            // Encabezado
            y += texto("AccesoSeguro · Reporte de turno", fuente: .boldSystemFont(ofSize: 18),
                       x: margen, y: y, ancho: pagina.width - 2 * margen) + 6
            let hora = formato("HH:mm")
            var periodo = "Sin lecturas"
            if let primera = lista.first, let ultima = lista.last {
                periodo = "De \(hora.string(from: primera.registradoEn)) a \(hora.string(from: ultima.registradoEn))"
            }
            let lineas = [
                "Portero: \(portero)",
                "Fecha: \(formato("dd/MM/yyyy").string(from: ahora)) · \(periodo) · Generado a las \(hora.string(from: ahora))",
                resumen(lista),
            ]
            for linea in lineas {
                y += texto(linea, fuente: .systemFont(ofSize: 11), x: margen, y: y,
                           ancho: pagina.width - 2 * margen) + 2
            }
            y += 14

            // Tabla, con el encabezado repetido en cada página
            y = encabezadoTabla(en: contexto, y: y)
            let fuenteFila = UIFont.systemFont(ofSize: 9)
            for registro in lista {
                let celdas = [
                    hora.string(from: registro.registradoEn),
                    registro.persona,
                    registro.detalle ?? "",
                    textoResultado(registro.resultado),
                    registro.observacion ?? "",
                ]
                let altoFila = zip(celdas, columnas).map { alto(de: $0, fuente: fuenteFila, ancho: $1.ancho - 6) }.max()! + 8
                if y + altoFila > pagina.height - margen {
                    contexto.beginPage()
                    y = encabezadoTabla(en: contexto, y: margen)
                }
                // La columna Resultado (índice 3) va en rojo si no fue un ingreso.
                let colorResultado: UIColor = registro.resultado == "INGRESO" ? .black : .systemRed
                var x = margen
                for (indice, (celda, columna)) in zip(celdas, columnas).enumerated() {
                    texto(celda, fuente: fuenteFila, x: x + 3, y: y + 4, ancho: columna.ancho - 6,
                          color: indice == 3 ? colorResultado : .black)
                    x += columna.ancho
                }
                y += altoFila
                linea(en: contexto, y: y)
            }
        }
        return archivo
    }

    /// "Ingresos: 3 · Rechazos por suplantación: 1 · Denegados: 2 · Total: 6"
    static func resumen(_ registros: [RegistroTurno]) -> String {
        let ingresos = registros.filter { $0.resultado == "INGRESO" }.count
        let rechazos = registros.filter { $0.resultado == "SUPLANTACION" }.count
        let denegados = registros.count - ingresos - rechazos
        return "Ingresos: \(ingresos) · Rechazos por suplantación: \(rechazos) · Denegados: \(denegados) · Total: \(registros.count)"
    }

    /// Versión corta para el encabezado de la tabla en la app: "Ingresos 3 · Rechazos 1 · Denegados 2".
    static func resumenCorto(_ registros: [RegistroTurno]) -> String {
        let ingresos = registros.filter { $0.resultado == "INGRESO" }.count
        let rechazos = registros.filter { $0.resultado == "SUPLANTACION" }.count
        return "Ingresos \(ingresos) · Rechazos \(rechazos) · Denegados \(registros.count - ingresos - rechazos)"
    }

    // MARK: - Dibujo

    private static func encabezadoTabla(en contexto: UIGraphicsPDFRendererContext, y: CGFloat) -> CGFloat {
        let alto: CGFloat = 20
        UIColor(white: 0.92, alpha: 1).setFill()
        contexto.fill(CGRect(x: margen, y: y, width: pagina.width - 2 * margen, height: alto))
        var x = margen
        for columna in columnas {
            texto(columna.titulo, fuente: .boldSystemFont(ofSize: 9), x: x + 3, y: y + 5, ancho: columna.ancho - 6)
            x += columna.ancho
        }
        return y + alto
    }

    private static func linea(en contexto: UIGraphicsPDFRendererContext, y: CGFloat) {
        UIColor(white: 0.85, alpha: 1).setFill()
        contexto.fill(CGRect(x: margen, y: y, width: pagina.width - 2 * margen, height: 0.5))
    }

    /// Dibuja el texto (con saltos de línea si no entra) y devuelve su alto.
    @discardableResult
    private static func texto(_ texto: String, fuente: UIFont, x: CGFloat, y: CGFloat, ancho: CGFloat,
                              color: UIColor = .black) -> CGFloat {
        let atributos: [NSAttributedString.Key: Any] = [.font: fuente, .foregroundColor: color]
        let medida = alto(de: texto, fuente: fuente, ancho: ancho)
        (texto as NSString).draw(with: CGRect(x: x, y: y, width: ancho, height: medida),
                                 options: .usesLineFragmentOrigin, attributes: atributos, context: nil)
        return medida
    }

    private static func alto(de texto: String, fuente: UIFont, ancho: CGFloat) -> CGFloat {
        let medida = (texto as NSString).boundingRect(with: CGSize(width: ancho, height: .greatestFiniteMagnitude),
                                                      options: .usesLineFragmentOrigin,
                                                      attributes: [.font: fuente], context: nil)
        return ceil(medida.height)
    }

    private static func formato(_ patron: String) -> DateFormatter {
        let formato = DateFormatter()
        formato.locale = Locale(identifier: "es_PE")
        formato.dateFormat = patron
        return formato
    }
}
