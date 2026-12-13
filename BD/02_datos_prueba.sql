-- =====================================================================
-- AccesoSeguro · Datos de prueba
-- Ejecutar después de 01_esquema.sql.
--
-- Antes de ejecutar:
-- 1. En la consola de Firebase (Authentication > Users > Add user),
--    crear cada usuario con su correo y una contraseña de prueba.
-- 2. Copiar el "User UID" que muestra Firebase y reemplazar cada
--    'UID_...' de abajo por el UID real.
--    Estado al 13/12/2026: ya tienen UID real el administrador (admin@),
--    el portero (seguridad@), la estudiante vigente (miembro@), Luis, María,
--    Diego y Armando. Los demás conservan su marcador hasta que se creen en Firebase.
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
  ('47bvXf3zF7WkNHhKlMz7Y1AV6uf1', 'admin@novaandina.test', 'A0001', 'Carmen', 'Rojas Salazar',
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
   1, '44567890', 3, 1, CURDATE() + INTERVAL 30 DAY, 'fotos/jose.jpg'),

  -- Caso 8: estudiante vigente con correo real, para mostrar en la demo que
  -- llega el correo de "¿Olvidaste tu contraseña?" (los demás correos son inventados)
  ('z1meqYdZaBMqXGqeqem0YJ3mOtj2', 'armando.paredes.235711@gmail.com', 'I202610007', 'Armando', 'Paredes Luna',
   1, '75678901', 1, 1, CURDATE() + INTERVAL 60 DAY, 'fotos/armando.jpg');

-- ---------------------------------------------------------------------
-- Pases de visitante (sección 6.5)
-- Fechas en hora de Lima (UTC-5, sin horario de verano), calculadas a
-- partir de UTC: CURDATE() daría la fecha UTC, que después de las 19:00
-- de Lima ya es el día siguiente. Son relativas al día de ejecución.
-- Los pases aprobados llevan su QR con un token fijo para poder
-- probarlos desde http/pases.http sin el portal.
-- ---------------------------------------------------------------------

SET @ana   = (SELECT id FROM usuario WHERE correo = 'miembro@accesoseguro.com');
SET @admin = (SELECT id FROM usuario WHERE correo = 'admin@novaandina.test');
SET @ahora = UTC_TIMESTAMP(3);
SET @hoy   = DATE(@ahora - INTERVAL 5 HOUR);   -- hoy en Lima
-- Fin del día de la visita en Lima, expresado en UTC (00:00 del día siguiente en Lima = 05:00 UTC)
SET @fin_hoy    = TIMESTAMP(@hoy + INTERVAL 1 DAY) + INTERVAL 5 HOUR;
SET @fin_manana = TIMESTAMP(@hoy + INTERVAL 2 DAY) + INTERVAL 5 HOUR;

-- Ids de catálogo: estado_pase 1 PENDIENTE, 2 APROBADO, 3 RECHAZADO, 4 ANULADO

-- 1. Invitado de Ana, pendiente para hoy: se aprueba en el portal durante la demo
INSERT INTO pase_visitante
  (nombres, apellidos, tipo_documento_id, numero_documento, motivo, fecha_visita,
   estado_pase_id, registrado_por, registrado_en)
VALUES ('Rosa', 'Medina Paz', 1, '08123456', 'Feria de proyectos del ciclo', @hoy,
        1, @ana, @ahora);

-- 2. Invitado de Ana, aprobado para hoy (QR válido hoy)
INSERT INTO pase_visitante
  (nombres, apellidos, tipo_documento_id, numero_documento, motivo, fecha_visita,
   estado_pase_id, registrado_por, registrado_en, revisado_por, revisado_en)
VALUES ('Carlos', 'Torres Medina', 1, '75123456', 'Feria de proyectos del ciclo', @hoy,
        2, @ana, @ahora, @admin, @ahora);
INSERT INTO codigo_qr (token, pase_visitante_id, generado_en, vence_en)
VALUES ('c0a1b2c3-0001-4000-8000-000000000001', LAST_INSERT_ID(), @ahora, @fin_hoy);

-- 3. Invitado de Ana, aprobado para mañana (hoy se deniega: PASE_FUERA_DE_FECHA)
INSERT INTO pase_visitante
  (nombres, apellidos, tipo_documento_id, numero_documento, motivo, fecha_visita,
   estado_pase_id, registrado_por, registrado_en, revisado_por, revisado_en)
VALUES ('Lucía', 'Torres Medina', 1, '76123456', 'Ceremonia de premiación', @hoy + INTERVAL 1 DAY,
        2, @ana, @ahora, @admin, @ahora);
INSERT INTO codigo_qr (token, pase_visitante_id, generado_en, vence_en)
VALUES ('c0a1b2c3-0002-4000-8000-000000000002', LAST_INSERT_ID(), @ahora, @fin_manana);

-- 4. Invitado de Ana, rechazado
INSERT INTO pase_visitante
  (nombres, apellidos, tipo_documento_id, numero_documento, motivo, fecha_visita,
   estado_pase_id, registrado_por, registrado_en, revisado_por, revisado_en, motivo_rechazo)
VALUES ('Jorge', 'Medina Paz', 1, '09123456', 'Visita al laboratorio', @hoy + INTERVAL 3 DAY,
        3, @ana, @ahora, @admin, @ahora, 'No hay ninguna actividad programada para ese día.');

-- 5. Visitante externo, creado por el administrador (nace aprobado)
INSERT INTO pase_visitante
  (nombres, apellidos, tipo_documento_id, numero_documento, empresa, motivo, fecha_visita,
   estado_pase_id, registrado_por, registrado_en, revisado_por, revisado_en)
VALUES ('Raúl', 'Quispe Mamani', 1, '45123456', 'Refrigeración Andina S.A.C.',
        'Mantenimiento del aire acondicionado del laboratorio 3', @hoy,
        2, @admin, @ahora, @admin, @ahora);
INSERT INTO codigo_qr (token, pase_visitante_id, generado_en, vence_en)
VALUES ('c0a1b2c3-0003-4000-8000-000000000003', LAST_INSERT_ID(), @ahora, @fin_hoy);

-- Los QR de los miembros y los eventos los genera la API; no se precargan.
