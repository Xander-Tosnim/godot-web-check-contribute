// A static server for a Godot web export.
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';

const TYPES = {
  '.html': 'text/html', '.js': 'application/javascript', '.wasm': 'application/wasm', '.json': 'application/json',
  '.png': 'image/png', '.svg': 'image/svg+xml', '.ico': 'image/x-icon', '.css': 'text/css',
};

/**
 * Serves `dir` on 127.0.0.1. `missing` collects the paths that were asked for and are not there.
 * `onRequest(req, res, path)` may answer a request itself by returning true: a test uses it to fake a fault.
 */
export async function serve(dir, { port = 0, page = 'index.html', isolate = true, onRequest } = {}) {
  const root = path.resolve(dir);
  const missing = [];
  const server = http.createServer((req, res) => {
    let rel;
    try {
      rel = decodeURIComponent(req.url.split('?')[0]).replace(/^\/+/, '') || page;
    } catch {
      res.writeHead(400).end();   // a malformed escape such as %E0%A4%A
      return;
    }
    if (onRequest && onRequest(req, res, rel)) return;
    const file = path.join(root, rel);
    const inside = path.relative(root, file);
    if (inside === '..' || inside.startsWith('..' + path.sep) || path.isAbsolute(inside)) {
      res.writeHead(403).end();
      return;
    }
    fs.stat(file, (err, st) => {
      if (err || !st.isFile()) {
        if (!/favicon\.ico$/.test(rel)) missing.push(rel);
        res.writeHead(404).end();
        return;
      }
      const headers = {
        'Content-Type': TYPES[path.extname(file).toLowerCase()] || 'application/octet-stream',
        'Content-Length': st.size,
        'Cache-Control': 'no-store',
      };
      // Required by an export with threads, harmless to one without.
      if (isolate) {
        headers['Cross-Origin-Opener-Policy'] = 'same-origin';
        headers['Cross-Origin-Embedder-Policy'] = 'require-corp';
      }
      res.writeHead(200, headers);
      // Streamed: a .pck can be a hundred megabytes, and every case loads it again.
      fs.createReadStream(file).on('error', () => res.destroy()).pipe(res);
    });
  });
  // Node closes an idle connection after 5 seconds and Chrome keeps it far longer. A fetch sent down it at that
  // moment fails as "TypeError: network error", and Godot's loader gives up. So Node outlasts Chrome here.
  server.keepAliveTimeout = 120_000;
  server.headersTimeout = 125_000;
  server.requestTimeout = 0;
  await new Promise((ok, no) => { server.once('error', no); server.listen(port, '127.0.0.1', ok); });
  return {
    url: `http://127.0.0.1:${server.address().port}/${page}`,
    missing,
    close: () => new Promise((ok) => { server.close(ok); server.closeAllConnections?.(); }),
  };
}
