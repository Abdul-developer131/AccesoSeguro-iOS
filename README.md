# AccesoSeguro

App iOS para el control de acceso en institutos: carnet digital con QR de un solo uso, Face ID y verificación con foto en la puerta.
Proyecto del curso Desarrollo de Aplicaciones Móviles II (Cibertec).

| Carpeta | Contenido |
|---|---|
| `AccesoSeguro/` | App iOS (Swift, UIKit) |
| `BD/` | Scripts de la base de datos MySQL |
| `accesoseguro-backend/` | API REST (Spring Boot) y portal del administrador (Thymeleaf) |

El backend y la base de datos están **desplegados en Railway** y la app ya apunta ahí: para usarla solo hacen falta Xcode e internet (sección *Despliegue*).

| | URL |
|---|---|
| API | https://backend-production-314049fe.up.railway.app |
| Portal del administrador | https://backend-production-314049fe.up.railway.app/admin |

Las secciones 1 a 3 explican cómo levantar todo en una Mac (**base de datos → backend → app**) para desarrollar sin tocar el despliegue.

---

## Requisitos

| Programa | Versión | Cómo comprobarlo |
|---|---|---|
| MySQL Server | 8.0.16 o superior | `mysql --version` o MySQL Workbench |
| JDK | 21 o superior | `java -version` |
| Xcode | 26.2 o superior | Xcode → About Xcode |
| Internet | — | Firebase (inicio de sesión) y la verificación del token la necesitan |

Para usar la app con el despliegue basta Xcode e internet; MySQL y el JDK solo hacen falta para levantar todo en local.

No hace falta instalar Maven: el backend trae `./mvnw`, que lo descarga solo. IntelliJ es opcional.

---

## 1. Base de datos

1. Inicia MySQL Server.
2. En MySQL Workbench, abre y ejecuta (rayo ⚡) en este orden:
   1. `BD/01_esquema.sql`: crea la base `accesoseguro`. **Si ya existía, la borra y la crea de nuevo.**
   2. `BD/02_datos_prueba.sql`: carga los usuarios de prueba.
   3. (Opcional) `BD/03_pruebas_restricciones.sql`: comprueba las restricciones. Debe mostrar 27 casos OK y no deja cambios.

   Desde la Terminal es equivalente:
   ```bash
   mysql -u root -p < BD/01_esquema.sql
   mysql -u root -p accesoseguro < BD/02_datos_prueba.sql
   ```

> **Antes de cada demo, vuelve a ejecutar `01` y `02`.** Las vigencias de prueba se calculan desde el día en que se ejecuta `02` (por ejemplo, Diego vence a los 5 días). Además, así se borran los QR y eventos de las pruebas anteriores.

---

## 2. Fotos

Las fotos de prueba ya están en `accesoseguro-backend/fotos/`: son rostros generados por IA (thispersondoesnotexist.com) de personas que no existen, con el sello "FOTO DE PRUEBA". Cada cuenta tiene su foto (`ana.jpg`) y su miniatura con el sufijo `_min` (`ana_min.jpg`), que es la que la API envía al portero.

Para agregar una foto nueva, crea la miniatura de 400 px con la herramienta que trae macOS:
```bash
cd accesoseguro-backend/fotos
sips -Z 400 nueva.jpg --out nueva_min.jpg
```

Si falta la miniatura del titular, validar su QR responde `500 FOTO_NO_DISPONIBLE`.

---

## 3. Backend

La contraseña de MySQL **no se escribe en ningún archivo**: se pasa con la variable de entorno `DB_PASSWORD`. El usuario es `root`.

### Desde la Terminal

```bash
cd accesoseguro-backend
export DB_PASSWORD='tu_contraseña_de_mysql'
./mvnw spring-boot:run
```

La primera vez descarga las dependencias (unos minutos, necesita internet). Está listo cuando aparece:

```
Started AccesoseguroBackendApplication in ... seconds
```

Para comprobarlo, en otra pestaña de la Terminal:

```bash
curl -i http://localhost:8080/api/me
```

Debe responder `HTTP/1.1 401`: la API está arriba y exige el token de Firebase. Para detener el backend, presiona `Ctrl + C`.

### Desde IntelliJ (opcional)

Abre la carpeta `accesoseguro-backend`. En **Run → Edit Configurations → AccesoseguroBackendApplication → Environment variables**, agrega `DB_PASSWORD=tu_contraseña`. No marques "Store as project file", para que la contraseña no termine en el repositorio.

### Ajustes útiles

| Variable de entorno | Para qué |
|---|---|
| `ACCESOSEGURO_QR_VIGENCIASEGUNDOS=300` | QR con vigencia de 5 min (para la demo; por defecto 60 s) |
| `SPRING_DATASOURCE_USERNAME=otro_usuario` | Si tu MySQL no usa `root` |
| `FOTOS_RAIZ=/ruta/a/otra/carpeta` | Si las fotos están fuera de `accesoseguro-backend` |

Ejemplo: `ACCESOSEGURO_QR_VIGENCIASEGUNDOS=300 ./mvnw spring-boot:run`

### Probar la API sin la app (IntelliJ)

En `accesoseguro-backend/http/` están las pruebas (`perfil.http`, `qr.http`, `accesos.http`, `decisiones.http`). Para usarlas:

1. Crea `accesoseguro-backend/http/http-client.private.env.json` (está ignorado por Git) con la contraseña de las cuentas de prueba, que se pide al equipo:
   ```json
   { "local": { "claveDePrueba": "CONTRASEÑA" } }
   ```
2. Abre un archivo `.http`, elige el entorno **local** en el selector "Run with" y ejecútalo.

---

## 4. App iOS

1. Abre `AccesoSeguro/AccesoSeguro.xcodeproj` en Xcode.
2. La app llama a la API desplegada en Railway (`APIConfig.baseURL` en `AccesoSeguro/Red/APIClient.swift`). Para usar el backend local del paso 3, cambia esa dirección a `http://localhost:8080`: el simulador comparte la red de la Mac.
3. Railway usa HTTPS. Para el backend local, iOS bloquea HTTP sin cifrar por defecto (App Transport Security); para permitirlo **solo hacia la red local**, el `Info.plist` ya incluye:
   ```xml
   <key>NSAppTransportSecurity</key>
   <dict>
       <key>NSAllowsLocalNetworking</key>
       <true/>
   </dict>
   ```
4. Ejecuta en un simulador (⌘R). Para la demo se usan dos simuladores: uno con la cuenta del miembro y otro con la del portero.
5. La primera vez que una cuenta de miembro entra aparece la guía inicial y luego el pedido de permiso de notificaciones (aviso de vencimiento). La guía se puede volver a ver en **Mi perfil → ?**.

---

## 5. Portal del administrador

Va dentro del backend: abre **https://backend-production-314049fe.up.railway.app/admin** (o **http://localhost:8080/admin** con el backend local) e inicia sesión con la cuenta del administrador.

| Página | Qué hace |
|---|---|
| **Panel** (`/admin`) | Ingresos, denegados y suplantaciones de hoy; barras de los últimos 7 días; tiempo promedio de verificación; invitaciones pendientes |
| **Bitácora** (`/admin/eventos`) | Ingresos y denegados con filtros (fechas, resultado, portero, nombre o documento) y alertas de seguridad de los últimos 7 días |
| **Usuarios** (`/admin/usuarios`) | Buscar cuentas; en la ficha, activar o desactivar (revocación inmediata) y cambiar la vigencia |
| **Invitaciones y pases** (`/admin/pases`) | Aprobar o rechazar invitaciones de visitantes y crear pases para visitantes externos (QR en PNG para descargar) |

---

## Despliegue (Railway)

Proyecto `merry-energy`, entorno `production`, con dos servicios: **MySQL** (sin acceso público) y **backend** (construido con `accesoseguro-backend/Dockerfile`). Plan Trial: 30 días desde el 13/12/2026; al terminar, los servicios se detienen salvo que se pase al plan Hobby.

Las variables del servicio `backend` toman los datos de la base por referencia, así que la contraseña no está en ningún archivo:

| Variable | Valor |
|---|---|
| `DB_URL` | `jdbc:mysql://${{MySQL.MYSQLHOST}}:${{MySQL.MYSQLPORT}}/accesoseguro?connectionTimeZone=UTC&forceConnectionTimeZoneToSession=true&allowPublicKeyRetrieval=true` |
| `DB_USERNAME` | `${{MySQL.MYSQLUSER}}` |
| `DB_PASSWORD` | `${{MySQL.MYSQLPASSWORD}}` |
| `ACCESOSEGURO_QR_VIGENCIASEGUNDOS` | `300` (vigencia del QR para la demo) |

Operación desde la Mac con la CLI de Railway (`brew install railway`, `railway login` y `railway link` en la raíz del repositorio, una sola vez):

- **Volver a desplegar el backend** tras un cambio:
  ```bash
  cd accesoseguro-backend
  railway up . --path-as-root --service backend
  ```
- **Recargar los datos antes de una demo** (las vigencias se calculan desde el día de la carga). Abre un túnel SSH cifrado y la consola de MySQL; la primera vez pide registrar una llave SSH (`ssh-keygen -t ed25519`):
  ```bash
  railway connect MySQL
  ```
  ```sql
  charset utf8mb4
  source BD/01_esquema.sql
  source BD/02_datos_prueba.sql
  exit
  ```
- **Ver los logs:** `railway logs --service backend` o el panel de Railway.

---

## Cuentas de prueba

Están en Firebase Authentication (proyecto `accesoseguro-daac5`) y en `02_datos_prueba.sql`. La contraseña se pide al equipo.

| Correo | Rol | Caso |
|---|---|---|
| `admin@novaandina.test` | Administrador | Portal web |
| `seguridad@accesoseguro.com` | Seguridad (portero) | Valida, confirma y rechaza |
| `miembro@accesoseguro.com` | Estudiante (Ana) | Vigente: genera QR |
| `luis.paredes@novaandina.test` | Estudiante | Vigencia vencida |
| `maria.campos@novaandina.test` | Estudiante | Cuenta inactiva |
| `diego.ramos@novaandina.test` | Estudiante | Vence en 5 días (aviso de vencimiento) |
| `armando.paredes.235711@gmail.com` | Estudiante | Correo real: muestra que llega el correo de "¿Olvidaste tu contraseña?" |

---

## Problemas comunes

| Síntoma | Causa probable | Solución |
|---|---|---|
| El backend no arranca: `Access denied for user 'root'` | `DB_PASSWORD` no definida o incorrecta | Revisa la variable en la misma Terminal donde ejecutas `./mvnw` |
| El backend no arranca: `Communications link failure` | MySQL no está iniciado | Inicia MySQL Server |
| El backend no arranca: `Schema-validation: missing table` o `wrong column type` | La base no existe o es de una versión anterior | Ejecuta `01` y `02` otra vez |
| El backend no arranca: `Port 8080 was already in use` | Otro backend sigue corriendo | Detén el otro (`Ctrl + C`) o cierra la ventana donde corre |
| `java: invalid target release: 21` o error de versión | JDK menor a 21 | Instala JDK 21 |
| Siempre 401 | Token vencido (dura 1 hora) o de otro proyecto de Firebase | Vuelve a iniciar sesión |
| 403 `CUENTA_NO_REGISTRADA` | El usuario de Firebase no está en MySQL | Ejecuta `02` otra vez |
| 403 `VIGENCIA_VENCIDA` con una cuenta que debería estar vigente | `02` se ejecutó hace días | Ejecuta `01` y `02` otra vez |
| 500 `FOTO_NO_DISPONIBLE` al validar | Falta la miniatura `_min` del titular | Paso 2 |
| El portal dice "Esta cuenta no es de administración" | El UID de Firebase del administrador no coincide con `02` | Revisa `firebase_uid` del administrador en `02` y ejecuta `01` y `02` otra vez |
| La app no conecta con la API | El backend no está corriendo, o falta `NSAllowsLocalNetworking` | Pasos 3 y 4 |

Documentación completa del proyecto (reglas de negocio, modelo de datos y contratos de la API): en el Project del curso.
