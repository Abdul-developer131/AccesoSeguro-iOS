-- =====================================================================
-- AccesoSeguro · Esquema de base de datos (MySQL 8.0.16 o superior)
-- Fuente: documentación del proyecto, secciones 9 y 9.7 (versión 2.0)
--
-- Notas:
-- * Requiere MySQL 8.0.16+ para que las restricciones CHECK se apliquen.
-- * Nombres de tablas en minúsculas: en Linux MySQL distingue mayúsculas
--   en los nombres de tabla y en macOS no; así el script funciona igual.
-- * Todos los tiempos se guardan en UTC. La conexión de la API también
--   debe usar UTC (p. ej. en Connector/J:
--   connectionTimeZone=UTC&forceConnectionTimeZoneToSession=true).
-- * Las claves foráneas no declaran ON DELETE: el comportamiento por
--   defecto de InnoDB (NO ACTION) equivale a RESTRICT. No se borran
--   usuarios ni catálogos; se desactivan. Además, MySQL no permite
--   acciones como CASCADE o SET NULL en columnas usadas por un CHECK.
-- =====================================================================

DROP DATABASE IF EXISTS accesoseguro;
CREATE DATABASE accesoseguro
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_0900_ai_ci;

USE accesoseguro;
SET time_zone = '+00:00';

-- ---------------------------------------------------------------------
-- Tablas de catálogo (ids fijos, sin autoincremento)
-- ---------------------------------------------------------------------

CREATE TABLE rol (
  id     TINYINT UNSIGNED NOT NULL,
  nombre VARCHAR(30)      NOT NULL,
  CONSTRAINT pk_rol PRIMARY KEY (id),
  CONSTRAINT uk_rol_nombre UNIQUE (nombre)
) ENGINE = InnoDB;

CREATE TABLE estado_usuario (
  id     TINYINT UNSIGNED NOT NULL,
  nombre VARCHAR(30)      NOT NULL,
  CONSTRAINT pk_estado_usuario PRIMARY KEY (id),
  CONSTRAINT uk_estado_usuario_nombre UNIQUE (nombre)
) ENGINE = InnoDB;

CREATE TABLE tipo_documento (
  id     TINYINT UNSIGNED NOT NULL,
  nombre VARCHAR(30)      NOT NULL,
  CONSTRAINT pk_tipo_documento PRIMARY KEY (id),
  CONSTRAINT uk_tipo_documento_nombre UNIQUE (nombre)
) ENGINE = InnoDB;

CREATE TABLE estado_qr (
  id     TINYINT UNSIGNED NOT NULL,
  nombre VARCHAR(30)      NOT NULL,
  CONSTRAINT pk_estado_qr PRIMARY KEY (id),
  CONSTRAINT uk_estado_qr_nombre UNIQUE (nombre)
) ENGINE = InnoDB;

CREATE TABLE motivo_denegacion (
  id     TINYINT UNSIGNED NOT NULL,
  nombre VARCHAR(30)      NOT NULL,
  CONSTRAINT pk_motivo_denegacion PRIMARY KEY (id),
  CONSTRAINT uk_motivo_denegacion_nombre UNIQUE (nombre)
) ENGINE = InnoDB;

CREATE TABLE estado_pase (
  id     TINYINT UNSIGNED NOT NULL,
  nombre VARCHAR(30)      NOT NULL,
  CONSTRAINT pk_estado_pase PRIMARY KEY (id),
  CONSTRAINT uk_estado_pase_nombre UNIQUE (nombre)
) ENGINE = InnoDB;

INSERT INTO rol (id, nombre) VALUES
  (1, 'ESTUDIANTE'),
  (2, 'DOCENTE'),
  (3, 'PERSONAL'),
  (4, 'SEGURIDAD'),
  (5, 'ADMINISTRADOR');

INSERT INTO estado_usuario (id, nombre) VALUES
  (1, 'ACTIVO'),
  (2, 'INACTIVO');

INSERT INTO tipo_documento (id, nombre) VALUES
  (1, 'DNI'),
  (2, 'CARNE_EXTRANJERIA'),
  (3, 'PASAPORTE');

INSERT INTO estado_qr (id, nombre) VALUES
  (1, 'EMITIDO'),
  (2, 'VALIDADO'),
  (3, 'CONSUMIDO');
  -- VENCIDO no se guarda: se deduce de vence_en (sección 9.3).

INSERT INTO motivo_denegacion (id, nombre) VALUES
  (1, 'QR_INVALIDO'),
  (2, 'QR_VENCIDO'),
  (3, 'QR_USADO'),
  (4, 'CUENTA_INACTIVA'),
  (5, 'VIGENCIA_VENCIDA'),
  (6, 'SUPLANTACION'),
  (7, 'PASE_FUERA_DE_FECHA'),        -- pase de visitante usado antes del día de la visita
  (8, 'RESPONSABLE_NO_HABILITADO');  -- quien registró el pase está inactivo o no vigente

INSERT INTO estado_pase (id, nombre) VALUES
  (1, 'PENDIENTE'),   -- lo solicitó un miembro; espera al administrador
  (2, 'APROBADO'),    -- tiene su QR (el pase de un externo nace aprobado)
  (3, 'RECHAZADO'),   -- con motivo de rechazo
  (4, 'ANULADO');     -- el invitante lo anuló mientras estaba pendiente

-- ---------------------------------------------------------------------
-- usuario
-- ---------------------------------------------------------------------

CREATE TABLE usuario (
  id                   INT UNSIGNED     NOT NULL AUTO_INCREMENT,
  firebase_uid         VARCHAR(128)     NOT NULL,
  correo               VARCHAR(254)     NOT NULL,
  codigo_institucional VARCHAR(20)      NULL,      -- el personal tercerizado puede no tenerlo
  nombres              VARCHAR(80)      NOT NULL,
  apellidos            VARCHAR(80)      NOT NULL,
  tipo_documento_id    TINYINT UNSIGNED NOT NULL,
  numero_documento     VARCHAR(15)      NOT NULL,  -- no único: doble rol = dos cuentas
  rol_id               TINYINT UNSIGNED NOT NULL,
  estado_usuario_id    TINYINT UNSIGNED NOT NULL DEFAULT 1,  -- se crea ACTIVO
  fecha_fin_vigencia   DATE             NOT NULL,  -- inclusiva, comparada en hora de Lima
  foto_ruta            VARCHAR(255)     NOT NULL,  -- foto obligatoria para todos
  primer_ingreso_en    DATETIME(3)      NULL,      -- lo llena la API en la primera llamada a /api/me;
                                                 -- nulo = la cuenta aún no se usó
  creado_en           DATETIME(3)      NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  actualizado_en       DATETIME(3)      NOT NULL DEFAULT CURRENT_TIMESTAMP(3)
                                                 ON UPDATE CURRENT_TIMESTAMP(3),
  CONSTRAINT pk_usuario PRIMARY KEY (id),
  CONSTRAINT uk_usuario_firebase_uid UNIQUE (firebase_uid),
  CONSTRAINT uk_usuario_correo UNIQUE (correo),
  CONSTRAINT uk_usuario_codigo_institucional UNIQUE (codigo_institucional),
  CONSTRAINT fk_usuario_tipo_documento
    FOREIGN KEY (tipo_documento_id) REFERENCES tipo_documento (id),
  CONSTRAINT fk_usuario_rol
    FOREIGN KEY (rol_id) REFERENCES rol (id),
  CONSTRAINT fk_usuario_estado_usuario
    FOREIGN KEY (estado_usuario_id) REFERENCES estado_usuario (id)
) ENGINE = InnoDB;

-- Búsqueda por documento en el portal (no único)
CREATE INDEX idx_usuario_documento ON usuario (tipo_documento_id, numero_documento);

-- ---------------------------------------------------------------------
-- pase_visitante (sección 6.5): autoriza el ingreso de una persona sin
-- cuenta. Lo solicita un miembro (invitado) o lo crea el administrador
-- (externo de una empresa). Es nominal: el portero compara nombre y
-- documento con el DNI físico.
-- ---------------------------------------------------------------------

CREATE TABLE pase_visitante (
  id                INT UNSIGNED     NOT NULL AUTO_INCREMENT,
  nombres           VARCHAR(80)      NOT NULL,
  apellidos         VARCHAR(80)      NOT NULL,
  tipo_documento_id TINYINT UNSIGNED NOT NULL,
  numero_documento  VARCHAR(15)      NOT NULL,
  empresa           VARCHAR(100)     NULL,      -- solo visitantes externos
  motivo            VARCHAR(255)     NOT NULL,
  fecha_visita      DATE             NOT NULL,  -- día de la visita en hora de Lima
  estado_pase_id    TINYINT UNSIGNED NOT NULL DEFAULT 1,  -- PENDIENTE
  registrado_por    INT UNSIGNED     NOT NULL,  -- miembro (invitado) o administrador (externo); lo valida la API
  registrado_en     DATETIME(3)      NOT NULL,
  revisado_por      INT UNSIGNED     NULL,      -- administrador que aprobó o rechazó
  revisado_en       DATETIME(3)      NULL,
  motivo_rechazo    VARCHAR(255)     NULL,
  CONSTRAINT pk_pase_visitante PRIMARY KEY (id),
  CONSTRAINT fk_pase_tipo_documento
    FOREIGN KEY (tipo_documento_id) REFERENCES tipo_documento (id),
  CONSTRAINT fk_pase_estado_pase
    FOREIGN KEY (estado_pase_id) REFERENCES estado_pase (id),
  CONSTRAINT fk_pase_registrado_por
    FOREIGN KEY (registrado_por) REFERENCES usuario (id),
  CONSTRAINT fk_pase_revisado_por
    FOREIGN KEY (revisado_por) REFERENCES usuario (id),
  -- Hora y administrador de la revisión van juntos
  CONSTRAINT chk_pase_revision_completa
    CHECK ((revisado_en IS NULL) = (revisado_por IS NULL)),
  -- Solo un pase APROBADO (2) o RECHAZADO (3) tiene revisión
  CONSTRAINT chk_pase_estado_revision
    CHECK ((estado_pase_id IN (2, 3)) = (revisado_en IS NOT NULL)),
  -- Rechazar exige un motivo, y solo un pase rechazado lo lleva
  CONSTRAINT chk_pase_motivo_rechazo
    CHECK ((estado_pase_id = 3) = (motivo_rechazo IS NOT NULL)),
  -- La revisión no puede ser anterior al registro
  CONSTRAINT chk_pase_tiempos
    CHECK (revisado_en IS NULL OR revisado_en >= registrado_en)
) ENGINE = InnoDB;

-- Límite de 3 pases por invitante y día (regla 6.5.4) y "Mis invitaciones";
-- también sirve como índice de la FK de registrado_por.
CREATE INDEX idx_pase_registrado_por_fecha ON pase_visitante (registrado_por, fecha_visita);

-- ---------------------------------------------------------------------
-- codigo_qr: el carnet de un miembro (dura segundos) o el QR de un
-- pase de visitante (vale hasta el fin del día de la visita)
-- ---------------------------------------------------------------------

CREATE TABLE codigo_qr (
  id           BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
  token        CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,  -- UUID aleatorio
  usuario_id   INT UNSIGNED     NULL,                 -- dueño, si es el carnet de un miembro (lo valida la API)
  pase_visitante_id INT UNSIGNED NULL,                -- o el pase, si es de un visitante
  estado_qr_id TINYINT UNSIGNED NOT NULL DEFAULT 1,   -- EMITIDO
  generado_en  DATETIME(3)      NOT NULL,
  vence_en     DATETIME(3)      NOT NULL,
  validado_en  DATETIME(3)      NULL,
  validado_por INT UNSIGNED     NULL,                 -- portero (rol seguridad; lo valida la API)
  CONSTRAINT pk_codigo_qr PRIMARY KEY (id),
  CONSTRAINT uk_codigo_qr_token UNIQUE (token),
  CONSTRAINT uk_codigo_qr_pase UNIQUE (pase_visitante_id),  -- un pase tiene un solo QR
  CONSTRAINT fk_codigo_qr_usuario
    FOREIGN KEY (usuario_id) REFERENCES usuario (id),
  CONSTRAINT fk_codigo_qr_pase
    FOREIGN KEY (pase_visitante_id) REFERENCES pase_visitante (id),
  CONSTRAINT fk_codigo_qr_estado_qr
    FOREIGN KEY (estado_qr_id) REFERENCES estado_qr (id),
  CONSTRAINT fk_codigo_qr_validado_por
    FOREIGN KEY (validado_por) REFERENCES usuario (id),
  -- Exactamente uno: el miembro dueño o el pase del visitante
  CONSTRAINT chk_codigo_qr_dueno_o_pase
    CHECK ((usuario_id IS NULL) <> (pase_visitante_id IS NULL)),
  -- El QR vence después de generarse
  CONSTRAINT chk_codigo_qr_vencimiento CHECK (vence_en > generado_en),
  -- Hora y portero de validación van juntos
  CONSTRAINT chk_codigo_qr_validacion_completa
    CHECK ((validado_en IS NULL) = (validado_por IS NULL)),
  -- EMITIDO <=> sin validar; VALIDADO y CONSUMIDO siempre pasaron por la validación
  CONSTRAINT chk_codigo_qr_estado_validacion
    CHECK ((estado_qr_id = 1) = (validado_en IS NULL))
) ENGINE = InnoDB;

-- ---------------------------------------------------------------------
-- evento_acceso (bitácora: solo se insertan registros, nunca se modifican)
-- ---------------------------------------------------------------------

CREATE TABLE evento_acceso (
  id                   BIGINT UNSIGNED  NOT NULL AUTO_INCREMENT,
  codigo_qr_id         BIGINT UNSIGNED  NULL,   -- nulo si el token leído no existe
  token_leido          VARCHAR(255)     NULL,   -- solo si codigo_qr_id es nulo
  portero_id           INT UNSIGNED     NOT NULL,
  motivo_denegacion_id TINYINT UNSIGNED NULL,   -- nulo = ingreso
  observacion          VARCHAR(255)     NULL,
  validado_en          DATETIME(3)      NOT NULL,
  registrado_en        DATETIME(3)      NOT NULL,
  CONSTRAINT pk_evento_acceso PRIMARY KEY (id),
  CONSTRAINT fk_evento_acceso_codigo_qr
    FOREIGN KEY (codigo_qr_id) REFERENCES codigo_qr (id),
  CONSTRAINT fk_evento_acceso_portero
    FOREIGN KEY (portero_id) REFERENCES usuario (id),
  CONSTRAINT fk_evento_acceso_motivo
    FOREIGN KEY (motivo_denegacion_id) REFERENCES motivo_denegacion (id),
  -- Exactamente uno: el QR encontrado o el texto leído
  CONSTRAINT chk_evento_qr_o_token
    CHECK ((codigo_qr_id IS NULL) <> (token_leido IS NULL)),
  -- Sin QR, el único motivo posible es QR_INVALIDO (1).
  -- Se usa <=> (igualdad segura ante nulos): con "=", un motivo nulo daría
  -- NULL en vez de FALSO, y un CHECK solo rechaza cuando el resultado es FALSO.
  CONSTRAINT chk_evento_sin_qr_es_invalido
    CHECK (codigo_qr_id IS NOT NULL OR motivo_denegacion_id <=> 1),
  -- La decisión no puede ser anterior a la validación
  CONSTRAINT chk_evento_tiempos CHECK (registrado_en >= validado_en),
  -- La observación solo acompaña a un rechazo por SUPLANTACION (6)
  -- (<=> por la misma razón que arriba)
  CONSTRAINT chk_evento_observacion
    CHECK (observacion IS NULL OR motivo_denegacion_id <=> 6)
) ENGINE = InnoDB;

-- Filtros por fecha en el portal
CREATE INDEX idx_evento_acceso_registrado_en ON evento_acceso (registrado_en);
