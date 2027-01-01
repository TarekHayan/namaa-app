// The small server of the tests, at a place that the app knows, and an internet
// that can be taken away: POST /check/net with "off" or "on".
import { spawn } from 'node:child_process';
import { createServer, request as ask } from 'node:http';

const child = spawn('node', ['supabase/tests/server.mjs'],
  { stdio: ['pipe', 'pipe', 'inherit'] });
const port = await new Promise((done, fail) => {
  child.stdout.on('data', (text) => {
    const [, found] = `${text}`.match(/port (\d+)/) ?? [];
    if (found) done(+found);
  });
  child.on('exit', (code) => fail(new Error(`the server ended: ${code}`)));
});
let on = true;
let slow = 0;
createServer((from, to) => {
  // What was asked, when, on which connection, and how it ended.
  const began = Date.now();
  const nth = from.socket.asked = (from.socket.asked ?? 0) + 1;
  const what = `${from.method} ${from.url.split('?')[0]} (${from.socket.remotePort}, request ${nth})`;
  const log = (text) => console.log(`${new Date().toISOString().slice(11, 23)} ${what} ${text}`);
  log('came');
  to.on('close', () => log(`${to.writableFinished ? to.statusCode : 'CUT'} after ${Date.now() - began} ms`));
  if (from.url === '/check/net') {
    let text = '';
    from.on('data', (part) => { text += part; });
    from.on('end', () => {
      on = text === 'rpc' ? 'rpc' : text !== 'off';
      slow = +(text.match(/^slow (\d+)$/)?.[1] ?? 0);
      to.end('ok');
    });
    return;
  }
  const lost = on === 'rpc' ? from.url.startsWith('/rest/') : !on;
  if (lost && !from.url.startsWith('/admin')) { from.socket.destroy(); return; }
  // The real server takes at most 72 bytes; the small one takes any length.
  if (/^\/auth\/v1\/(signup|user)/.test(from.url) && from.method !== 'GET') {
    const parts = [];
    from.on('data', (part) => parts.push(part));
    from.on('end', () => {
      const body = Buffer.concat(parts);
      if (Buffer.byteLength(JSON.parse(body).password ?? '') > 72) {
        to.writeHead(400, { 'content-type': 'application/json',
          'x-supabase-api-version': '2024-01-01' });
        to.end(JSON.stringify({ code: 'validation_failed',
          message: 'Password cannot be longer than 72 characters' }));
        return;
      }
      setTimeout(() => {
        const next = ask({ port, host: '127.0.0.1', path: from.url,
          method: from.method, headers: from.headers }, (answer) => {
          to.writeHead(answer.statusCode, answer.headers);
          answer.pipe(to);
        });
        next.on('error', () => to.destroy());
        next.end(body);
      }, slow);
    });
    return;
  }
  setTimeout(() => {
    const next = ask({ port, host: '127.0.0.1', path: from.url,
      method: from.method, headers: from.headers }, (answer) => {
      to.writeHead(answer.statusCode, answer.headers);
      answer.pipe(to);
    });
    next.on('error', () => to.destroy());
    from.pipe(next);
  }, from.url.startsWith('/admin') ? 0 : slow);
}).on('upgrade', (_, socket) => socket.destroy())
  .listen(54399, '127.0.0.1', () => console.log('the server is ready'));
