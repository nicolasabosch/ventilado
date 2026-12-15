// Servidor de prueba para Ventilado. Uso: node server/server.js  (puerto con PORT=4000)
const http = require('http');
const os = require('os');

const port = process.env.PORT || 3000;

http.createServer((req, res) => {
  let body = '';
  req.on('data', (c) => (body += c));
  req.on('end', () => {
    let pretty = body;
    try { pretty = JSON.stringify(JSON.parse(body), null, 2); } catch (_) {}
    console.log(`\n[${new Date().toLocaleTimeString()}] ${req.method} ${req.url}\n${pretty}`);
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end('{"ok":true}');
  });
}).listen(port, '0.0.0.0', () => {
  console.log('Servidor de prueba listo. URL para poner en la app:');
  for (const nets of Object.values(os.networkInterfaces()))
    for (const n of nets)
      if (n.family === 'IPv4' && !n.internal) console.log(`  http://${n.address}:${port}`);
});
