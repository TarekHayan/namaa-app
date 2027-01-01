// The hand and the eyes of the check: a real finger, mouse or keyboard of each
// system, and its real screen. The app asks for them by HTTP.
//   node check/hand.mjs <device> <folder for the reports>
import { execFile, spawn } from 'node:child_process';
import { appendFileSync, existsSync, readFileSync, writeFileSync } from 'node:fs';
import { createServer } from 'node:http';

const [device, reports] = process.argv.slice(2);
const wait = (ms) => new Promise((done) => setTimeout(done, ms));
const run = (file, ...args) => new Promise((done, fail) =>
  execFile(file, args.map(String), { timeout: 150000 }, (error, out, err) =>
    error ? fail(new Error(`${file} ${args.join(' ')}: ${error.message} ${err}`)) : done(out.trim())));
const sh = (line) => run('bash', '-c', line);
const later = (file, ...args) => {
  spawn(file, args.map(String), { stdio: 'ignore' }).on('error', console.error);
};

const adb = (...args) => run('adb', ...args);
const pull = (x, y, z) => adb('emu', 'sensor', 'set', 'acceleration', `${x}:${y}:${z}`);
const android = {
  tap: (x, y) => adb('shell', 'input', 'tap', x, y),
  drag: (x, y, a, b, ms) => adb('shell', 'input', 'swipe', x, y, a, b, ms),
  hold: (x, y, ms) => later('adb', 'shell', 'input', 'swipe', x, y, x, y, ms),
  back: () => adb('shell', 'input', 'keyevent', 4),
  type: (text) => adb('shell', 'input', 'text', text),
  key: (name) => adb('shell', 'input', 'keyevent', { backspace: 67, enter: 66, n: 42 }[name]),
  state: async () => (await adb('shell', 'dumpsys', 'input_method')).split('\n').filter((line) => /mCurMethodId|inputType|mServedView|mServedInputConnection|initialSel|mCursorSel|mInputShown|hintText/.test(line)).join('\n').slice(0, 3000),
  // Back puts the keyboard away first, where there is one.
  keyboard: async () => (await adb('shell', 'dumpsys', 'input_method')).includes('mInputShown=true') ? 'shown' : 'hidden',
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
  turn: async (to) => {
    await adb('shell', 'settings', 'put', 'system', 'accelerometer_rotation', 0);
    await adb('shell', 'settings', 'put', 'system', 'user_rotation', to === 'side' ? 1 : 0);
  },
};

// The window has no frame of the system, so a place in the app is one in it.
const window = async () => (await run('xdotool', 'search', '--onlyvisible', '--name', '^Namaa$')).split('\n').pop();
const to = async (x, y) => run('xdotool', 'mousemove', '--window', await window(), x, y);
const names = { tab: 'Tab', esc: 'Escape', space: 'space', enter: 'Return', backspace: 'BackSpace', up: 'Up', down: 'Down', left: 'Left', right: 'Right' };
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
  type: (text) => run('xdotool', 'type', '--delay', 40, text),
  keys: (name, n, gap) => { later('xdotool', 'key', '--repeat', n, '--delay', gap, names[name] ?? name); },
};

// `hand.swift` and `hand.py` know the same words.
const words = ['tap', 'move', 'down', 'up', 'drag', 'pull', 'scroll', 'key', 'type', 'buttons'];
const by = (...start) => ({
  ...Object.fromEntries(words.map((word) => [word, (...args) => run(...start, word, ...args)])),
  keys: (...args) => { later(...start, 'keys', ...args); },
});
const mac = by('./hand');
const windows = by('python', 'check/hand.py');

const iphone = {
  key: async (name) => {
    try {
      await run('osascript', '-e', 'tell application "Simulator" to activate', '-e', `tell application "System Events" to key code ${{ backspace: 51, enter: 36 }[name]}`);
    } catch (error) {
      console.log(`the simulator hears no key: ${error.message.slice(0, 300)}`);
      return 'no';
    }
  },
  // The keyboard of this Mac, which the simulator hears.
  type: async (text) => {
    try {
      await run('osascript', '-e', 'tell application "Simulator" to activate', '-e', `tell application "System Events" to keystroke "${text}"`);
    } catch (error) {
      console.log(`the simulator is not typed into: ${error.message.slice(0, 300)}`);
      return 'no';
    }
  },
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

// The internet is the server beside the app: it stops answering.
const net = async (to) => {
  await fetch('http://127.0.0.1:54399/check/net', { method: 'POST', body: to });
};
for (const hand of [android, linux, mac, windows, iphone]) hand.net = net;

const hands = { android, linux, mac, windows, iphone, ipad: iphone };
const eyes = {
  android: (file) => sh(`adb exec-out screencap -p > ${file}`),
  linux: (file) => run('import', '-window', 'root', file),
  mac: (file) => run('screencapture', '-x', file),
  windows: (file) => run('python', 'check/hand.py', 'picture', file),
  // The simulator sometimes never answers; asked again, it does.
  iphone: async (file) => {
    for (let i = 0; ; i++) {
      try {
        return await new Promise((done, fail) => execFile('xcrun',
          ['simctl', 'io', process.env.PHONE ?? 'booted', 'screenshot', file],
          { timeout: 35000, killSignal: 'SIGKILL' }, (error) => error ? fail(error) : done()));
      } catch (error) {
        console.log(`no picture, try ${i + 1}: ${error.message.slice(0, 200)}`);
        if (i === 2) throw error;
      }
    }
  },
};
eyes.ipad = eyes.iphone;

const say = (name, text) => {
  console.log(`${name} | ${text}`);
  appendFileSync(`${reports}/${name}.txt`, `${text}\n`);
};

createServer(async (request, response) => {
  const [, what, says, title] = request.url.split('/');
  // An app on iOS cannot read the settings it was launched with, so the tablet
  // says it is the phone.
  const name = device === 'ipad' ? device : says;
  const parts = [];
  for await (const part of request) parts.push(part);
  const body = Buffer.concat(parts);
  const text = what === 'image' ? title : `${body}`;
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
    // The app drew itself.
    if (what === 'image') {
      const [, language, theme] = readFileSync(`${reports}/${name}.run`, 'utf8').trim().split(' ');
      writeFileSync(`${reports}/${name}-${language}-${theme}-${title}.png`, body);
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
