// Servidor de prueba para Ventilado. Uso: node server/server.js  (puerto con PORT=4000)
const http = require('http');
const os = require('os');

const port = process.env.PORT || 3000;
const scans = []; // en memoria: se vacía al reiniciar

const page = `<!DOCTYPE html>
<html lang="es"><meta charset="utf-8"><title>Ventilado</title>
<style>
  body { font-family: system-ui, sans-serif; margin: 24px; }
  table { border-collapse: collapse; width: 100%; }
  th, td { text-align: left; padding: 8px 12px; border-bottom: 1px solid #ddd; overflow-wrap: anywhere; }
  th { background: #0277BD; color: #fff; }
</style>
<h1>Ventilado</h1>
<p id="info">Esperando lecturas...</p>
<table><thead><tr><th>Hora<th>Dispositivo<th>Código<th>Formato<th>scanId<th>Versión</tr></thead><tbody id="rows"></tbody></table>
<script>
  async function refresh() {
    const info = document.getElementById('info');
    try {
      const scans = await (await fetch('/scans')).json();
      info.textContent = scans.length ? 'Lecturas: ' + scans.length : 'Esperando lecturas...';
      document.getElementById('rows').replaceChildren(...scans.reverse().map((s) => {
        const tr = document.createElement('tr');
        for (const v of [new Date(s.received).toLocaleTimeString(), s.deviceId, s.data, s.format, s.scanId, s.appVersion])
          tr.insertCell().textContent = v ?? '';
        return tr;
      }));
    } catch (_) { info.textContent = 'Sin conexión con el servidor'; }
  }
  refresh();
  setInterval(refresh, 1000);
</script></html>`;

http.createServer((req, res) => {
  if (req.method === 'GET') {
    const json = req.url === '/scans';
    res.writeHead(200, { 'Content-Type': json ? 'application/json' : 'text/html; charset=utf-8' });
    return res.end(json ? JSON.stringify(scans) : page);
  }
  let body = '';
  req.on('data', (c) => (body += c));
  req.on('end', () => {
    let pretty = body;
    let scan = { data: body };
    try { scan = JSON.parse(body); pretty = JSON.stringify(scan, null, 2); } catch (_) {}
    scans.push({ ...scan, received: new Date() });
    console.log(`\n[${new Date().toLocaleTimeString()}] ${req.method} ${req.url}\n${pretty}`);
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end('{"ok":true}');
  });
}).listen(port, '0.0.0.0', () => {
  console.log(`Tabla de lecturas: http://localhost:${port}`);
  console.log('Servidor de prueba listo. URL para poner en la app:');
  for (const nets of Object.values(os.networkInterfaces()))
    for (const n of nets)
      if (n.family === 'IPv4' && !n.internal) console.log(`  http://${n.address}:${port}`);
});
