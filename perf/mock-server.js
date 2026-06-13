const http = require('http');
const url = require('url');

const port = process.env.PORT || 8080;

function parseQuery(reqUrl) {
  const u = url.parse(reqUrl, true);
  return u.query;
}

const server = http.createServer((req, res) => {
  const pathname = url.parse(req.url).pathname;

  if (pathname === '/actuator/health') {
    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify({ status: 'UP' }));
    return;
  }

  if (pathname === '/multas/consulta') {
    const q = parseQuery(req.url);
    // find first param
    const keys = Object.keys(q);
    if (keys.length === 0) {
      res.writeHead(400, { 'Content-Type': 'application/json' });
      res.end(JSON.stringify({ error: 'missing query param' }));
      return;
    }

    const tipo = keys[0];
    const valor = q[tipo];

    // simple deterministic response
    const response = {
      tipo,
      valor,
      resultados: [
        { id: 1, descripcion: 'Multa simulada', monto: 10000 }
      ]
    };

    res.writeHead(200, { 'Content-Type': 'application/json' });
    res.end(JSON.stringify(response));
    return;
  }

  res.writeHead(404, { 'Content-Type': 'application/json' });
  res.end(JSON.stringify({ error: 'not found' }));
});

server.listen(port, () => {
  console.log(`Mock server listening on http://localhost:${port}`);
});

// graceful shutdown
process.on('SIGINT', () => process.exit(0));
