-- =====================================================================
-- AccesoSeguro · Datos de prueba (entrega del 50 %)
-- Ejecutar después de 01_esquema.sql.
--
-- Antes de ejecutar:
-- 1. En la consola de Firebase (Authentication > Users > Add user),
--    crear cada usuario con su correo y una contraseña de prueba.
-- 2. Copiar el "User UID" que muestra Firebase y reemplazar cada
--    'UID_...' de abajo por el UID real.
--    Estado al 02/12/2026: ya tienen UID real el portero (seguridad@),
--    la estudiante vigente (miembro@), Luis, María y Diego. Los demás
--    conservan su marcador hasta que se creen en Firebase.
-- 3. Poner las fotos en la carpeta de fotos de la API con los nombres
--    indicados en foto_ruta (y su miniatura con sufijo _min).
--    Sugerencia: usar fotos de los integrantes del equipo, con su
--    consentimiento, en lugar de fotos de terceros.
--
-- Las fechas de vigencia son relativas al día de ejecución, para que
-- los casos (vigente, vencido, por vencer) sigan siendo válidos.
-- =====================================================================

USE accesoseguro;
SET time_zone = '+00:00';

-- Ids de catálogo usados abajo:
--   tipo_documento: 1 DNI, 2 CARNE_EXTRANJERIA, 3 PASAPORTE
--   rol:            1 ESTUDIANTE, 2 DOCENTE, 3 PERSONAL, 4 SEGURIDAD, 5 ADMINISTRADOR
--   estado_usuario: 1 ACTIVO, 2 INACTIVO

INSERT INTO usuario
  (firebase_uid, correo, codigo_institucional, nombres, apellidos,
   tipo_documento_id, numero_documento, rol_id, estado_usuario_id,
   fecha_fin_vigencia, foto_ruta)
VALUES
  -- Administrador (usa el portal, no la app)
  ('UID_ADMIN', 'admin@novaandina.test', 'A0001', 'Carmen', 'Rojas Salazar',
   1, '40123456', 5, 1, CURDATE() + INTERVAL 365 DAY, 'fotos/admin.jpg'),

  -- Porteros (rol seguridad): uno propio y uno tercerizado sin código
  ('2JeYLcpreeZ6vv4QTKoKgl4p9323', 'seguridad@accesoseguro.com', 'S0001', 'Julio', 'Huamán Quispe',
   1, '41234567', 4, 1, CURDATE() + INTERVAL 180 DAY, 'fotos/portero1.jpg'),
  ('UID_PORTERO_2', 'portero2@novaandina.test', NULL, 'Rosa', 'Flores Ccama',
   1, '42345678', 4, 1, CURDATE() + INTERVAL 90 DAY, 'fotos/portero2.jpg'),

  -- Caso 1: estudiante vigente (flujo feliz)
  ('1tx9suMYJwcLWzV0XMU9qBppLqH3', 'miembro@accesoseguro.com', 'I202610001', 'Ana', 'Torres Medina',
   1, '71234567', 1, 1, CURDATE() + INTERVAL 60 DAY, 'fotos/ana.jpg'),

  -- Caso 2: estudiante con vigencia vencida -> VIGENCIA_VENCIDA
  ('EiiSzkHtdjTQzwTAGEd3PUBf9802', 'luis.paredes@novaandina.test', 'I202510002', 'Luis', 'Paredes Vega',
   1, '72345678', 1, 1, CURDATE() - INTERVAL 10 DAY, 'fotos/luis.jpg'),

  -- Caso 3: estudiante desactivado (retiro a mitad de ciclo) -> CUENTA_INACTIVA
  ('Dv6fMJSzlYdanBx1Iy6bQ0pXQ2o1', 'maria.campos@novaandina.test', 'I202610003', 'María', 'Campos Ríos',
   1, '73456789', 1, 2, CURDATE() + INTERVAL 60 DAY, 'fotos/maria.jpg'),

  -- Caso 4: estudiante con vigencia por vencer (aviso de vencimiento)
  ('6ASKjBM1BgWPtzmsOejhrSWszbU2', 'diego.ramos@novaandina.test', 'I202610004', 'Diego', 'Ramos Soto',
   1, '74567890', 1, 1, CURDATE() + INTERVAL 5 DAY, 'fotos/diego.jpg'),

  -- Caso 5: estudiante extranjero (carné de extranjería)
  ('UID_EST_EXTRANJERO', 'valeria.mendez@novaandina.test', 'I202610005', 'Valeria', 'Méndez Gil',
   2, '001234567', 1, 1, CURDATE() + INTERVAL 60 DAY, 'fotos/valeria.jpg'),

  -- Caso 6: doble rol. La misma persona como docente y como estudiante:
  -- dos cuentas, dos correos, mismo documento (por eso no es único)
  ('UID_DOC_DOBLE', 'pedro.salas@novaandina.test', 'D0001', 'Pedro', 'Salas Núñez',
   1, '43456789', 2, 1, CURDATE() + INTERVAL 150 DAY, 'fotos/pedro_doc.jpg'),
  ('UID_EST_DOBLE', 'pedro.salas.est@novaandina.test', 'I202610006', 'Pedro', 'Salas Núñez',
   1, '43456789', 1, 1, CURDATE() + INTERVAL 60 DAY, 'fotos/pedro_est.jpg'),

  -- Caso 7: personal tercerizado (limpieza) sin código institucional
  ('UID_PERSONAL_TERC', 'jose.lazo@novaandina.test', NULL, 'José', 'Lazo Arias',
   1, '44567890', 3, 1, CURDATE() + INTERVAL 30 DAY, 'fotos/jose.jpg');

-- Los QR y los eventos los genera la API; no se precargan.
