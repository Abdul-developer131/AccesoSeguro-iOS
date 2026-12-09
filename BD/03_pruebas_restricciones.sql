-- =====================================================================
-- AccesoSeguro · Pruebas de las restricciones
-- Ejecutar después de 01 y 02, COMPLETO, con el rayo (no hace falta
-- activar "continuar tras un error").
--
-- Cada caso se ejecuta dentro del procedimiento `probar`, que captura el
-- error y lo anota en una tabla temporal. Al final se muestra una tabla
-- con el caso, el error esperado, el obtenido y OK o FALLA:
--   * Casos A: deben fallar con el código indicado.
--   * Casos B: deben funcionar (código esperado 0).
-- Todo se deshace al final con ROLLBACK; no queda ningún dato.
-- =====================================================================

USE accesoseguro;
SET time_zone = '+00:00';
ROLLBACK;  -- por si quedó abierta una transacción de una corrida anterior

-- Procedimiento auxiliar (se crea antes de la transacción: CREATE PROCEDURE
-- confirma implícitamente cualquier transacción abierta)
DROP PROCEDURE IF EXISTS probar;
DELIMITER $$
CREATE PROCEDURE probar(IN p_caso VARCHAR(5), IN p_descripcion VARCHAR(60),
                        IN p_esperado INT, IN p_sql TEXT)
BEGIN
  DECLARE v_codigo INT DEFAULT 0;
  DECLARE v_mensaje TEXT DEFAULT NULL;
  DECLARE CONTINUE HANDLER FOR SQLEXCEPTION
    GET DIAGNOSTICS CONDITION 1 v_codigo = MYSQL_ERRNO, v_mensaje = MESSAGE_TEXT;
  SET @sql_prueba = p_sql;
  PREPARE sentencia FROM @sql_prueba;
  EXECUTE sentencia;
  DEALLOCATE PREPARE sentencia;
  INSERT INTO resultado_prueba
  VALUES (p_caso, p_descripcion, p_esperado, v_codigo,
          IF(v_codigo = p_esperado, 'OK', 'FALLA'), v_mensaje);
END$$
DELIMITER ;

DROP TEMPORARY TABLE IF EXISTS resultado_prueba;
CREATE TEMPORARY TABLE resultado_prueba (
  caso        VARCHAR(5),
  descripcion VARCHAR(60),
  esperado    INT,
  obtenido    INT,
  resultado   VARCHAR(5),
  mensaje     TEXT
);

START TRANSACTION;

-- Usuarios de apoyo (por correo, para no depender de los ids)
SET @ana     = (SELECT id FROM usuario WHERE correo = 'miembro@accesoseguro.com');
SET @portero = (SELECT id FROM usuario WHERE correo = 'seguridad@accesoseguro.com');

-- QR válido de apoyo, ya validado por el portero
INSERT INTO codigo_qr (token, usuario_id, estado_qr_id, generado_en, vence_en, validado_en, validado_por)
VALUES ('11111111-1111-4111-8111-111111111111', @ana, 2,
        NOW(3), NOW(3) + INTERVAL 60 SECOND, NOW(3), @portero);
SET @qr = LAST_INSERT_ID();

-- Pase de apoyo, pendiente, de Ana
INSERT INTO pase_visitante (nombres, apellidos, tipo_documento_id, numero_documento, motivo,
                            fecha_visita, registrado_por, registrado_en)
VALUES ('Prueba', 'Apoyo', 1, '70000099', 'Prueba', CURDATE(), @ana, NOW(3));
SET @pase = LAST_INSERT_ID();

-- Casos (A: deben fallar; B: deben funcionar)
CALL probar('A1', 'Rol inexistente', 1452,
  'INSERT INTO usuario (firebase_uid, correo, nombres, apellidos, tipo_documento_id, numero_documento, rol_id, fecha_fin_vigencia, foto_ruta) VALUES (''UID_X1'', ''x1@novaandina.test'', ''X'', ''X'', 1, ''70000001'', 9, CURDATE(), ''fotos/x.jpg'')');
CALL probar('A2', 'Usuario sin foto', 1048,
  'INSERT INTO usuario (firebase_uid, correo, nombres, apellidos, tipo_documento_id, numero_documento, rol_id, fecha_fin_vigencia, foto_ruta) VALUES (''UID_X2'', ''x2@novaandina.test'', ''X'', ''X'', 1, ''70000002'', 1, CURDATE(), NULL)');
CALL probar('A3', 'Correo repetido', 1062,
  'INSERT INTO usuario (firebase_uid, correo, nombres, apellidos, tipo_documento_id, numero_documento, rol_id, fecha_fin_vigencia, foto_ruta) VALUES (''UID_X3'', ''miembro@accesoseguro.com'', ''X'', ''X'', 1, ''70000003'', 1, CURDATE(), ''fotos/x.jpg'')');
CALL probar('A4', 'QR vence antes de generarse', 3819,
  'INSERT INTO codigo_qr (token, usuario_id, generado_en, vence_en) VALUES (''22222222-2222-4222-8222-222222222222'', @ana, NOW(3), NOW(3) - INTERVAL 1 SECOND)');
CALL probar('A5', 'QR VALIDADO sin hora de validacion', 3819,
  'INSERT INTO codigo_qr (token, usuario_id, estado_qr_id, generado_en, vence_en) VALUES (''33333333-3333-4333-8333-333333333333'', @ana, 2, NOW(3), NOW(3) + INTERVAL 60 SECOND)');
CALL probar('A6', 'Validacion sin portero', 3819,
  'INSERT INTO codigo_qr (token, usuario_id, estado_qr_id, generado_en, vence_en, validado_en) VALUES (''44444444-4444-4444-8444-444444444444'', @ana, 2, NOW(3), NOW(3) + INTERVAL 60 SECOND, NOW(3))');
CALL probar('A7', 'Evento con QR y token_leido', 3819,
  'INSERT INTO evento_acceso (codigo_qr_id, token_leido, portero_id, validado_en, registrado_en) VALUES (@qr, ''texto'', @portero, NOW(3), NOW(3))');
CALL probar('A8', 'Evento sin QR ni token_leido', 3819,
  'INSERT INTO evento_acceso (portero_id, motivo_denegacion_id, validado_en, registrado_en) VALUES (@portero, 1, NOW(3), NOW(3))');
CALL probar('A9', 'Token inexistente con motivo distinto', 3819,
  'INSERT INTO evento_acceso (token_leido, portero_id, motivo_denegacion_id, validado_en, registrado_en) VALUES (''texto-cualquiera'', @portero, 2, NOW(3), NOW(3))');
CALL probar('A10', 'Token inexistente como ingreso', 3819,
  'INSERT INTO evento_acceso (token_leido, portero_id, validado_en, registrado_en) VALUES (''texto-cualquiera'', @portero, NOW(3), NOW(3))');
CALL probar('A11', 'Decision anterior a la validacion', 3819,
  'INSERT INTO evento_acceso (codigo_qr_id, portero_id, validado_en, registrado_en) VALUES (@qr, @portero, NOW(3), NOW(3) - INTERVAL 1 SECOND)');
CALL probar('A12', 'Observacion en un ingreso', 3819,
  'INSERT INTO evento_acceso (codigo_qr_id, portero_id, observacion, validado_en, registrado_en) VALUES (@qr, @portero, ''nota'', NOW(3), NOW(3))');
CALL probar('A13', 'Borrar un usuario con QR', 1451,
  'DELETE FROM usuario WHERE id = @ana');
CALL probar('B1', 'Ingreso confirmado (2.4 s)', 0,
  'INSERT INTO evento_acceso (codigo_qr_id, portero_id, validado_en, registrado_en) VALUES (@qr, @portero, NOW(3), NOW(3) + INTERVAL 2400000 MICROSECOND)');
CALL probar('B2', 'Reutilizacion del mismo QR', 0,
  'INSERT INTO evento_acceso (codigo_qr_id, portero_id, motivo_denegacion_id, validado_en, registrado_en) VALUES (@qr, @portero, 3, NOW(3), NOW(3))');
CALL probar('B3', 'Token inexistente', 0,
  'INSERT INTO evento_acceso (token_leido, portero_id, motivo_denegacion_id, validado_en, registrado_en) VALUES (''https://sitio-cualquiera.com'', @portero, 1, NOW(3), NOW(3))');
CALL probar('B4', 'Suplantacion con observacion', 0,
  'INSERT INTO evento_acceso (codigo_qr_id, portero_id, motivo_denegacion_id, observacion, validado_en, registrado_en) VALUES (@qr, @portero, 6, ''La persona no coincide con la foto'', NOW(3), NOW(3) + INTERVAL 3 SECOND)');

CALL probar('A14', 'QR sin miembro ni pase', 3819,
  'INSERT INTO codigo_qr (token, generado_en, vence_en) VALUES (''55555555-5555-4555-8555-555555555555'', NOW(3), NOW(3) + INTERVAL 60 SECOND)');
CALL probar('A15', 'QR con miembro y pase a la vez', 3819,
  'INSERT INTO codigo_qr (token, usuario_id, pase_visitante_id, generado_en, vence_en) VALUES (''66666666-6666-4666-8666-666666666666'', @ana, @pase, NOW(3), NOW(3) + INTERVAL 60 SECOND)');
CALL probar('A16', 'Pase aprobado sin revision', 3819,
  'UPDATE pase_visitante SET estado_pase_id = 2 WHERE id = @pase');
CALL probar('A17', 'Pase rechazado sin motivo', 3819,
  'UPDATE pase_visitante SET estado_pase_id = 3, revisado_por = @ana, revisado_en = NOW(3) WHERE id = @pase');
CALL probar('A18', 'Motivo de rechazo en un pase aprobado', 3819,
  'UPDATE pase_visitante SET estado_pase_id = 2, revisado_por = @ana, revisado_en = NOW(3), motivo_rechazo = ''x'' WHERE id = @pase');
CALL probar('A19', 'Pase pendiente con revision', 3819,
  'UPDATE pase_visitante SET revisado_por = @ana, revisado_en = NOW(3) WHERE id = @pase');
CALL probar('A20', 'Estado de pase inexistente', 1452,
  'UPDATE pase_visitante SET estado_pase_id = 9 WHERE id = @pase');
CALL probar('B5', 'QR de un pase de visitante', 0,
  'INSERT INTO codigo_qr (token, pase_visitante_id, generado_en, vence_en) VALUES (''77777777-7777-4777-8777-777777777777'', @pase, NOW(3), NOW(3) + INTERVAL 1 DAY)');
CALL probar('A21', 'Segundo QR para el mismo pase', 1062,
  'INSERT INTO codigo_qr (token, pase_visitante_id, generado_en, vence_en) VALUES (''88888888-8888-4888-8888-888888888888'', @pase, NOW(3), NOW(3) + INTERVAL 1 DAY)');
CALL probar('B6', 'Anular un pase pendiente', 0,
  'UPDATE pase_visitante SET estado_pase_id = 4 WHERE id = @pase');

-- Resultado 1: tabla de casos (todas las filas deben decir OK)
SELECT caso, descripcion, esperado, obtenido, resultado, mensaje
FROM resultado_prueba;

-- Resultado 2: eventos insertados por los casos B, con su titular
-- (EVENTO -> CODIGO_QR -> USUARIO, o -> PASE_VISITANTE si es un visitante)
SELECT e.id,
       COALESCE(m.nombre, 'INGRESO')                                  AS resultado,
       COALESCE(u.nombres, p.nombres)                                 AS titular,
       TIMESTAMPDIFF(MICROSECOND, e.validado_en, e.registrado_en) / 1e6 AS segundos
FROM evento_acceso e
LEFT JOIN codigo_qr q         ON q.id = e.codigo_qr_id
LEFT JOIN usuario u           ON u.id = q.usuario_id
LEFT JOIN pase_visitante p    ON p.id = q.pase_visitante_id
LEFT JOIN motivo_denegacion m ON m.id = e.motivo_denegacion_id
ORDER BY e.id;

ROLLBACK;

-- Limpieza
DROP PROCEDURE IF EXISTS probar;
DROP TEMPORARY TABLE IF EXISTS resultado_prueba;
