# Ventilado: guía para retomar el proyecto

Punto de entrada para quien continúe el proyecto, persona o IA. Los comandos son para PowerShell en Windows, desde la raíz del repo.

## Qué es

Dos piezas que se hablan por HTTP:

1. **App Android (Flutter)**, `lib/main.dart`: escanea códigos con la cámara y hace un `POST` JSON por cada lectura.
2. **Servidor de prueba (Node, sin dependencias)**, `server/server.js`: recibe los POST y los muestra en una tabla web.

| Archivo | Contenido |
|---|---|
| `lib/main.dart` | Toda la app: una pantalla, configuración persistida, escáner y envío |
| `android/app/src/main/kotlin/com/iflow/ventilado/MainActivity.kt` | Bip al leer un código (`ToneGenerator`, volumen de multimedia) |
| `server/server.js` | Servidor y página de la tabla |
| `android/app/src/main/AndroidManifest.xml` | Nombre, permisos y `usesCleartextTraffic` (permite `http://`) |
| `assets/icon/ventilador.png` | Ícono fuente. Si cambia: `dart run flutter_launcher_icons` |
| `README.md` | Uso de la app y formato del JSON |
| `docs/INSTALACION.md` | Instalación detallada con adb por cable |

## Levantar todo

### 1. Requisitos

- Flutter stable **3.50.3 o posterior** (Dart 3.14.3; el código usa el paquete `material_ui`). Verificar con `flutter doctor`.
- Android SDK. `adb` está en `$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe` y puede no estar en el `PATH`.
- Node.js.
- Un teléfono Android físico: el emulador no sirve bien para escanear.

### 2. Servidor

Queda corriendo, así que usar una terminal aparte:

```powershell
node server/server.js
```

Imprime las URLs de la PC. La tabla está en `http://localhost:3000`. Para comprobarlo sin teléfono:

```powershell
Invoke-RestMethod http://localhost:3000 -Method Post -ContentType 'application/json' -Body '{"deviceId":"prueba","data":"123","format":"qrCode"}'
(Invoke-WebRequest http://localhost:3000/scans -UseBasicParsing).Content
```

El primero responde `ok: True`; el segundo devuelve la lectura.

### 3. Compilar la app

```powershell
flutter pub get
flutter analyze
flutter build apk --release
```

Resultado: `build\app\outputs\flutter-apk\app-release.apk`.

### 4. Conectar el teléfono

**Por cable:** ver [docs/INSTALACION.md](docs/INSTALACION.md).

**Por Wi‑Fi** (Android 11 o posterior, misma red que la PC): en el teléfono, **Opciones de desarrollador → Depuración inalámbrica → Vincular dispositivo con código**. Usar la IP, el puerto y el código que muestra:

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb pair IP:PUERTO_DE_VINCULACION CODIGO
& $adb connect IP:PUERTO_DE_CONEXION
& $adb devices
```

Los dos puertos son distintos: el de conexión está en la pantalla principal de Depuración inalámbrica. Vincular se hace una sola vez; el código lo tiene que dar quien tenga el teléfono.

### 5. Instalar y probar

```powershell
& $adb install -r build\app\outputs\flutter-apk\app-release.apk
```

En la app, aceptar el permiso de cámara y poner como URL la que imprimió el servidor, por ejemplo `http://192.168.1.162:3000`. Al escanear, la app muestra `HTTP 200` y la fila aparece en la tabla.

## Tropiezos conocidos

- **`HandshakeException: WRONG_VERSION_NUMBER`**: la URL tiene `https://` y el servidor de prueba solo habla `http://`.
- **Timeout desde el teléfono**: redes Wi‑Fi distintas, IP de un adaptador virtual, o el firewall bloquea Node. La regla tiene que valer para el perfil de la red (Privada o Pública); se ve con `Get-NetConnectionProfile`.
- **`adb connect` falla**: falta vincular, o cambió el puerto (cambia al reactivar la depuración inalámbrica).
- **`EADDRINUSE`**: ya hay un servidor en el puerto. Usar otro: `$env:PORT = 4000; node server/server.js`.

## Comportamiento a tener en cuenta

- Solo se leen los códigos que están enteros dentro del recuadro central (`_windowSize` en `lib/main.dart`). Si entran varios, se envía uno solo.
- Después de cada lectura se ignora cualquier código durante 1 segundo, y el mismo código durante 2.
- Si un envío falla, la lectura **se pierde**: no hay reintentos ni cola sin conexión.
- El servidor guarda las lecturas **en memoria**: se borran al reiniciarlo. No tiene autenticación; es solo para pruebas en red local.
- El APK de release se firma con la clave de debug de cada PC. Uno compilado en otra PC no actualiza al instalado: hay que desinstalar antes (`& $adb uninstall com.iflow.ventilado`), y se pierden el ID y la URL guardados.
- No hay tests automáticos. La verificación es `flutter analyze`, compilar y probar en un teléfono.

## Estado y pendientes

Probado en un teléfono real: instalación, cámara, envío de un EAN‑13 al servidor, recuadro de lectura, bip, y que el ID y la URL sigan guardados al actualizar y reabrir la app. Sin probar: lectura de un QR.

Pendiente de decidir: la tabla consulta `/scans` cada 1 segundo. La idea es pasar el servidor a **.NET 10** con actualización en vivo: Server-Sent Events si la pantalla solo muestra lecturas, SignalR si también tiene que mandar algo a los teléfonos. No está empezado; **confirmar con el dueño del proyecto antes de implementarlo**. Si se mantiene el mismo JSON por `POST`, la app no necesita cambios.
