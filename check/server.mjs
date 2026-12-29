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
