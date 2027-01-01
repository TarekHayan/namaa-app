import { createServer } from 'node:http';
createServer(async (q, s) => { let t = []; for await (const p of q) t.push(p); console.log(`${Buffer.concat(t)}`); s.end('ok'); setTimeout(() => process.exit(0), 300); }).listen(54400, '127.0.0.1');
setTimeout(() => { console.log('nothing was heard'); process.exit(1); }, 400000);
