# Ventilado

App Android que lee códigos de barras y QR con la cámara y envía cada lectura por `POST` a un endpoint configurable.

Para retomar el proyecto y levantar todo desde cero (persona o IA): [AGENTS.md](AGENTS.md).

## Cómo funciona

- La cámara queda abierta y lee cualquier QR o código de barras (EAN, UPC, Code 128, Code 39, DataMatrix, PDF417, Aztec, etc.).
- Solo lee los códigos que están enteros dentro del recuadro blanco del centro, aunque la cámara muestre más.
- Al leer un código suena un bip, con el volumen de multimedia del teléfono. Indica que lo leyó, no que el envío haya llegado.
- Por cada lectura envía un `POST` con `Content-Type: application/json`. Entre una lectura y otra espera 1 segundo, o 2 si es el mismo código.
- El ID de dispositivo (por defecto `ring-001`) y la URL del endpoint se guardan en el teléfono y siguen ahí al cerrar y reabrir la app.

JSON que se envía:

```json
{
  "deviceId": "ring-001",
  "data": "7790001234567",
  "format": "ean13",
  "scanId": "3f2b8c1e-5a4d-4f6e-9b1c-0d2e7a8b9c10",
  "timestamp": "2026-12-15T10:00:00.000Z",
  "appVersion": "1.0.0"
}
```

| Campo | Contenido |
|---|---|
| `deviceId` | El ID cargado en la app |
| `data` | Valor leído del código |
| `format` | Tipo de código (`qrCode`, `ean13`, `code128`, ...) |
| `scanId` | UUID único por lectura, para detectar duplicados o reintentos |
| `timestamp` | Fecha y hora de la lectura, en UTC (ISO 8601) |
| `appVersion` | Versión de la app que hizo el envío |

## Usar la app

1. Instalá el APK en el teléfono (guía completa con adb por cable: [docs/INSTALACION.md](docs/INSTALACION.md)). Android pide permitir instalar apps de orígenes desconocidos.
2. Abrí **Ventilado** y aceptá el permiso de cámara.
3. Completá **ID de dispositivo** y **URL del endpoint** (por ejemplo `http://192.168.1.162:3000`).
4. Apuntá la cámara a un código. Abajo aparece el resultado del envío: `Enviado: ... (HTTP 200)` o el error.

## Probar con el servidor interno

`server/server.js` es un servidor de prueba que corre en tu PC y muestra cada POST que recibe. Solo necesita [Node.js](https://nodejs.org); no hay que instalar dependencias.

1. Desde la carpeta del proyecto:

   ```powershell
   node server/server.js
   ```

   Para usar otro puerto: `$env:PORT = 4000; node server/server.js`.

2. Al arrancar imprime las URLs de tu PC:

   ```
   Tabla de lecturas: http://localhost:3000
   Servidor de prueba listo. URL para poner en la app:
     http://192.168.1.162:3000
   ```

   Si hay más de una, usá la que corresponde a tu Wi‑Fi (normalmente `192.168.x.x`). Las de adaptadores virtuales (WSL, Hyper-V, VPN) no sirven.
3. Poné esa URL en el campo **URL del endpoint** de la app.
4. Abrí `http://localhost:3000` en la PC y escaneá un código. La lectura aparece en la tabla en 1 segundo, y el JSON en la consola. Las lecturas se guardan en memoria: se borran al reiniciar el servidor.

Requisitos:

- El teléfono y la PC deben estar en la **misma red Wi‑Fi**.
- La primera vez, Windows pregunta si permite a Node.js usar la red. Aceptá para el tipo de red que tenga tu Wi‑Fi (**privada** o **pública**); si no, el teléfono no llega a la PC.
- La app admite `http://` además de `https://`, así que sirve con el servidor de prueba sin certificado.

## Compilar

Requiere [Flutter](https://docs.flutter.dev/get-started/install) con el Android SDK.

```powershell
flutter pub get
flutter build apk --release
```

El APK queda en `build/app/outputs/flutter-apk/app-release.apk`. Está firmado con la clave de debug: sirve para probar, no para publicar en Play Store.

Para correr directo en un teléfono conectado por USB (con depuración USB activada): `flutter run`.

## Problemas comunes

| Síntoma | Causa probable |
|---|---|
| `Error enviando ...: SocketException` / timeout | PC y teléfono en redes distintas, o el firewall de Windows bloquea Node.js |
| `Error enviando ...` con un mensaje sobre URL o host | La URL está vacía o mal escrita (falta `http://`) |
| La cámara no abre | Falta el permiso de cámara: habilitalo en Ajustes → Apps → Ventilado |
| HTTP 404 / 500 | El endpoint existe pero rechazó la petición; revisá la ruta de la URL |
