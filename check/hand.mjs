// The hand and the eyes of the check: a real finger, mouse or keyboard of each
// system, and its real screen. The app asks for them by HTTP.
//   node check/hand.mjs <device> <folder for the reports>
import { execFile, spawn } from 'node:child_process';
import { appendFileSync, existsSync, readFileSync } from 'node:fs';
import { createServer } from 'node:http';

const [device, reports] = process.argv.slice(2);
const wait = (ms) => new Promise((done) => setTimeout(done, ms));
const run = (file, ...args) => new Promise((done, fail) =>
  execFile(file, args.map(String), { timeout: 30000 }, (error, out, err) =>
    error ? fail(new Error(`${file} ${args.join(' ')}: ${error.message} ${err}`)) : done(out.trim())));
const sh = (line) => run('bash', '-c', line);
const later = (file, ...args) => {
  spawn(file, args.map(String), { stdio: 'ignore' }).on('error', console.error);
};

const adb = (...args) => run('adb', ...args);
const pull = (x, y, z) => adb('emu', 'sensor', 'set', 'acceleration', `${x}:${y}:${z}`);
const android = {
  tap: (x, y) => adb('shell', 'input', 'tap', x, y),
  // Each tap is a program of its own there, which starts slowly, so all start
  // at once: a person taps faster than this phone starts them one by one.
  taps: (...at) => {
    let line = '';
    for (let i = 0; i < at.length; i += 2) line += `(sleep ${(i * 0.2).toFixed(1)}; input tap ${at[i]} ${at[i + 1]}) & `;
    return adb('shell', `${line} wait`);
  },
  drag: (x, y, a, b, ms) => adb('shell', 'input', 'swipe', x, y, a, b, ms),
  hold: (x, y, ms) => later('adb', 'shell', 'input', 'swipe', x, y, x, y, ms),
  back: () => adb('shell', 'input', 'keyevent', 4),
  tilt: pull,
  // To one side and the other, as a hand does.
  shake: async (n) => {
    for (let i = 0; i < +n; i++) {
      const from = Date.now();
      await pull(i % 2 ? -28 : 28, 7, 7);
      await wait(Math.max(0, 170 - (Date.now() - from)));
    }
    await pull(0, 7, 7);
  },
  net: async (to) => {
    const it = to === 'on' ? 'enable' : 'disable';
    await adb('shell', 'svc', 'wifi', it);
    await adb('shell', 'svc', 'data', it);
  },
  turn: async (to) => {
    await adb('shell', 'settings', 'put', 'system', 'accelerometer_rotation', 0);
    await adb('shell', 'settings', 'put', 'system', 'user_rotation', to === 'side' ? 1 : 0);
  },
};

// The window has no frame of the system, so a place in the app is one in it.
const window = async () => (await run('xdotool', 'search', '--onlyvisible', '--name', '^Namaa$')).split('\n').pop();
const to = async (x, y) => run('xdotool', 'mousemove', '--window', await window(), x, y);
const names = { space: 'space', enter: 'Return', up: 'Up', down: 'Down', left: 'Left', right: 'Right' };
const linux = {
  tap: async (x, y) => { await to(x, y); await wait(40); await run('xdotool', 'click', 1); },
  move: to,
  down: async (x, y) => { await to(x, y); await wait(40); await run('xdotool', 'mousedown', 1); },
  up: async (x, y) => { await to(x, y); await wait(40); await run('xdotool', 'mouseup', 1); },
  drag: async (...way) => {
    await linux.pull(...way);
    await run('xdotool', 'mouseup', 1);
  },
  pull: async (x, y, a, b, ms) => {
    await linux.down(x, y);
    for (let i = 1; i <= 12; i++) {
      await to(Math.round(+x + (a - x) * i / 12), Math.round(+y + (b - y) * i / 12));
      await wait(ms / 12);
    }
  },
  scroll: async (by, x, y) => { await to(x, y); await run('xdotool', 'click', by < 0 ? 4 : 5); },
  key: (name) => run('xdotool', 'key', names[name] ?? name),
  keys: (name, n, gap) => { later('xdotool', 'key', '--repeat', n, '--delay', gap, names[name] ?? name); },
};

// `hand.swift` and `hand.py` know the same words.
const words = ['tap', 'move', 'down', 'up', 'drag', 'pull', 'scroll', 'key', 'buttons'];
const by = (...start) => ({
  ...Object.fromEntries(words.map((word) => [word, (...args) => run(...start, word, ...args)])),
  keys: (...args) => { later(...start, 'keys', ...args); },
});
const mac = by('./hand');
const windows = by('python', 'check/hand.py');

const iphone = {
  // Only the menu of the simulator turns it.
  turn: async (where) => {
    const item = where === 'side' ? 'Rotate Left' : 'Rotate Right';
    try {
      await run('osascript', '-e', `tell application "System Events" to tell process "Simulator" to click menu item "${item}" of menu "Device" of menu bar 1`);
    } catch (error) {
      console.log(`the simulator does not turn: ${error.message.slice(0, 300)}`);
      return 'no';
    }
  },
  tilt: () => 'no',
};

const hands = { android, linux, mac, windows, iphone, ipad: iphone };
const eyes = {
  android: (file) => sh(`adb exec-out screencap -p > ${file}`),
  linux: (file) => run('import', '-window', 'root', file),
  mac: (file) => run('screencapture', '-x', file),
  windows: (file) => run('python', 'check/hand.py', 'picture', file),
  iphone: (file) => run('xcrun', 'simctl', 'io', process.env.PHONE ?? 'booted', 'screenshot', file),
};
eyes.ipad = eyes.iphone;

const say = (name, text) => {
  console.log(`${name} | ${text}`);
  appendFileSync(`${reports}/${name}.txt`, `${text}\n`);
};

createServer(async (request, response) => {
  const [, what, name] = request.url.split('/');
  let text = '';
  for await (const part of request) text += part;
  try {
    let answer = 'ok';
    if (what === 'run') {
      const file = `${reports}/${name}.run`;
      answer = existsSync(file) ? readFileSync(file, 'utf8') : '';
    }
    if (what === 'say') say(name, text);
    if (what === 'picture') {
      const [run, language, theme] = readFileSync(`${reports}/${name}.run`, 'utf8').trim().split(' ');
      await eyes[name](`${reports}/${name}-${language}-${theme}-${text}.png`);
    }
    if (what === 'hand') {
      const [word, ...args] = text.split(' ');
      answer = await hands[name][word](...args) || 'ok';
    }
    response.end(answer);
  } catch (error) {
    console.log(`${name} ! ${what} ${text}: ${error.message.slice(0, 500)}`);
    response.statusCode = 500;
    response.end(error.message);
  }
}).listen(+(process.env.CHECK_PORT ?? 54400), '127.0.0.1', () => console.log(`the hand is ready for ${device}`));
