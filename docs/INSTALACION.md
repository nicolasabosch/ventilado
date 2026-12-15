# Guía de instalación de Ventilado (Windows + cable USB)

Cómo compilar la app e instalarla en un teléfono Android conectado por cable con `adb`.

Índice: [1. Requisitos](#1-requisitos) · [2. Activar la depuración USB](#2-activar-la-depuración-usb-en-el-teléfono) · [3. Instalar adb](#3-instalar-y-verificar-adb-en-la-pc) · [4. Conectar](#4-conectar-el-teléfono) · [5. Compilar](#5-compilar-el-apk) · [6. Instalar el APK](#6-instalar-el-apk) · [7. Primer uso](#7-primer-uso) · [8. Problemas](#8-problemas-comunes)

## 1. Requisitos

- PC con Windows, [Flutter](https://docs.flutter.dev/get-started/install/windows/mobile) y el Android SDK (se instala con Android Studio).
- Teléfono Android con cable USB que transmita datos (algunos cables solo cargan).
- Para probar el envío de lecturas: [Node.js](https://nodejs.org) (ver el [README](../README.md#probar-con-el-servidor-interno)).

Verificá la instalación de Flutter:

```powershell
flutter doctor
```

Debe marcar `[√]` en Flutter y en Android toolchain. Si dice `Some Android licenses not accepted`, ejecutá `flutter doctor --android-licenses` y aceptá las licencias.

## 2. Activar la depuración USB en el teléfono

1. **Ajustes → Acerca del teléfono** y tocá **7 veces** seguidas **Número de compilación** (en algunas marcas está dentro de *Información de software*). Aparece "Ahora eres desarrollador".
2. Volvé a **Ajustes → Sistema → Opciones de desarrollador** (la ruta cambia según la marca; también se puede buscar "desarrollador").
3. Activá **Depuración por USB**.
4. En Xiaomi/Redmi/POCO, también activá **Instalar mediante USB**. En otras marcas puede aparecer como **Instalar apps vía USB**.

## 3. Instalar y verificar adb en la PC

`adb` (Android Debug Bridge) viene en el paquete **Platform-Tools** del Android SDK. Si tenés Android Studio, ya está en:

```
%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe
```

Si no existe, abrí Android Studio → **SDK Manager → SDK Tools** → marcá **Android SDK Platform-Tools** → Apply. También se descarga suelto desde https://developer.android.com/tools/releases/platform-tools.

Probalo con la ruta completa:

```powershell
& "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe" version
```

### Usar `adb` desde cualquier carpeta (opcional)

Agregá Platform-Tools al `PATH` del usuario y **abrí una terminal nueva**:

```powershell
$p = "$env:LOCALAPPDATA\Android\Sdk\platform-tools"
[Environment]::SetEnvironmentVariable("Path", [Environment]::GetEnvironmentVariable("Path", "User") + ";$p", "User")
```

Después, `adb version` debe funcionar sin ruta. El resto de la guía asume que `adb` está en el `PATH`; si no, reemplazalo por la ruta completa.

## 4. Conectar el teléfono

1. Conectá el cable. Si el teléfono pregunta el modo USB, elegí **Transferencia de archivos (MTP)**.
2. En el teléfono aparece **"¿Permitir la depuración por USB?"** con la huella de la PC. Marcá **Permitir siempre desde esta computadora** y tocá **Permitir**.
3. Verificá:

   ```powershell
   adb devices
   ```

   Debe aparecer una línea con el número de serie y `device`:

   ```
   List of devices attached
   R58M1234ABC    device
   ```

| Estado | Significado |
|---|---|
| `device` | Listo |
| `unauthorized` | No aceptaste el aviso en el teléfono. Desconectá, reconectá y aceptalo |
| `offline` | Conexión trabada. Ejecutá `adb kill-server` y después `adb devices` |
| (lista vacía) | Revisá cable, modo USB y driver (ver [Problemas](#8-problemas-comunes)) |

Flutter también debe ver el teléfono con `flutter devices`.

## 5. Compilar el APK

Desde la carpeta del proyecto:

```powershell
flutter pub get
flutter build apk --release
```

La primera vez tarda varios minutos (descarga Gradle y componentes del SDK). El resultado:

```
build\app\outputs\flutter-apk\app-release.apk
```

El APK queda firmado con la clave de debug: sirve para probar y repartir entre equipos propios, pero no para publicar en Play Store.

## 6. Instalar el APK

### Opción A: con adb (recomendada)

```powershell
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

Debe terminar en `Success`. `-r` reinstala conservando los datos, así que sirve también para actualizar.

Para desinstalar: `adb uninstall com.iflow.ventilado`.

### Opción B: con Flutter, compila e instala en un paso

```powershell
flutter run --release
```

Sin `--release` corre en modo debug, que es más lento y deja la app atada a la PC mientras la usás.

### Opción C: copiar el archivo

Copiá `app-release.apk` al teléfono (cable, Drive, etc.), abrilo desde el administrador de archivos y aceptá **instalar apps de orígenes desconocidos** si lo pide.

## 7. Primer uso

1. Abrí **Ventilado** (ícono de ventilador celeste).
2. Aceptá el permiso de cámara. Si lo rechazaste antes, se puede dar sin tocar el teléfono:

   ```powershell
   adb shell pm grant com.iflow.ventilado android.permission.CAMERA
   ```

3. Completá **ID de dispositivo** y **URL del endpoint**. Para probar en tu PC, levantá el servidor (`node server/server.js`) y usá la URL que imprime. Detalles en el [README](../README.md#probar-con-el-servidor-interno).
4. Escaneá un código y mirá la consola del servidor.

Para ver los mensajes de la app mientras la usás:

```powershell
adb logcat -s flutter
```

## 8. Problemas comunes

| Síntoma | Qué hacer |
|---|---|
| `adb` no se reconoce como comando | Falta el `PATH` (paso 3). Usá la ruta completa o abrí una terminal nueva después de editar el `PATH` |
| `adb devices` no lista nada | Probá otro cable o puerto USB, volvé a elegir **Transferencia de archivos**, y confirmá que **Depuración por USB** sigue activada |
| El teléfono no aparece y Windows no tiene driver | Instalá el driver USB del fabricante, o el [Google USB Driver](https://developer.android.com/studio/run/win-usb) desde SDK Manager → SDK Tools |
| `unauthorized` | Aceptá el aviso de depuración en el teléfono. Si no aparece: Opciones de desarrollador → **Revocar autorizaciones de depuración USB** y reconectá |
| `INSTALL_FAILED_USER_RESTRICTED` | En Xiaomi/Redmi/POCO, activá **Instalar mediante USB** (paso 2) |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | Hay otra versión con firma distinta. Ejecutá `adb uninstall com.iflow.ventilado` y reinstalá |
| `flutter build apk` falla por licencias | Ejecutá `flutter doctor --android-licenses` |
| La app abre pero no envía | Mirá el mensaje de error al pie de la pantalla; causas habituales en el [README](../README.md#problemas-comunes) |
