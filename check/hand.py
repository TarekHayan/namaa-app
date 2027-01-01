"""The mouse and the keyboard of Windows, inside the window of the app."""
import ctypes
import os
import sys
import tempfile
import time
from ctypes import wintypes

user = ctypes.windll.user32
user.SetProcessDPIAware()
word, args = sys.argv[1], sys.argv[2:]


def ours(window):
    """Not another Namaa that is open here."""
    only = os.environ.get('CHECK_QUIET')
    if not only:
        return True
    pid = wintypes.DWORD()
    user.GetWindowThreadProcessId(wintypes.HWND(window), ctypes.byref(pid))
    kernel = ctypes.windll.kernel32
    kernel.OpenProcess.restype = wintypes.HANDLE
    process = wintypes.HANDLE(kernel.OpenProcess(0x1000, False, pid))
    name, size = ctypes.create_unicode_buffer(1024), wintypes.DWORD(1024)
    kernel.QueryFullProcessImageNameW(process, 0, name, ctypes.byref(size))
    kernel.CloseHandle(process)
    return only in name.value


user.FindWindowExW.restype = wintypes.HWND
window = user.FindWindowExW(None, None, None, 'Namaa')
while window and not ours(window):
    window = user.FindWindowExW(None, wintypes.HWND(window), None, 'Namaa')
if not window:
    sys.exit('the app has no window')

KEYS = {'backspace': 0x08, 'tab': 0x09, 'esc': 0x1B, 'space': 0x20, 'enter': 0x0D, 'left': 0x25, 'up': 0x26, 'right': 0x27, 'down': 0x28}


def to(x, y):
    at = wintypes.POINT(int(float(x)), int(float(y)))
    user.ClientToScreen(wintypes.HWND(window), ctypes.byref(at))
    user.SetCursorPos(at.x, at.y)
    user.mouse_event(1, 0, 0, 0, 0)
    time.sleep(.04)


def key(name):
    code = KEYS.get(name) or ord(name)
    scan = user.MapVirtualKeyW(code, 0)
    extended = 1 if 0x25 <= code <= 0x28 else 0
    user.keybd_event(code, scan, extended, 0)
    time.sleep(.035)
    user.keybd_event(code, scan, extended | 2, 0)
    time.sleep(.035)


class Key(ctypes.Structure):
    _fields_ = [('code', wintypes.WORD), ('scan', wintypes.WORD), ('flags', wintypes.DWORD),
                ('time', wintypes.DWORD), ('extra', ctypes.c_size_t), ('rest', ctypes.c_byte * 8)]


class Input(ctypes.Structure):
    _fields_ = [('kind', wintypes.DWORD), ('key', Key)]


def unicode(letter):
    for flags in (4, 6):
        one = Input(1, Key(0, ord(letter), flags, 0, 0))
        if user.SendInput(1, ctypes.byref(one), ctypes.sizeof(Input)) != 1:
            sys.exit(f'not typed: {letter}')
        time.sleep(.035)


def write(text):
    for letter in text:
        what = user.VkKeyScanW(ctypes.c_wchar(letter))
        if what & 0xFFFF == 0xFFFF:
            # No key of this keyboard has it, such as Arabic on an English one.
            unicode(letter)
            continue
        shift = what >> 8 & 1
        if shift:
            user.keybd_event(0x10, user.MapVirtualKeyW(0x10, 0), 0, 0)
        key(chr(what & 0xFF))
        if shift:
            user.keybd_event(0x10, user.MapVirtualKeyW(0x10, 0), 2, 0)


if os.environ.get('CHECK_QUIET'):
    # Only the window hears it: the mouse and the keyboard of the person at
    # this computer stay theirs.
    view = user.FindWindowExW(wintypes.HWND(window), None, None, None)

    def post(message, w, l):
        user.PostMessageW(wintypes.HWND(view), message, ctypes.c_size_t(w), ctypes.c_ssize_t(l))

    held = os.path.join(tempfile.gettempdir(), 'namaa-check-held')

    def to(x, y):
        global last
        last = int(float(y)) << 16 | int(float(x))
        post(0x200, 1 if os.path.exists(held) else 0, last)
        time.sleep(.02)

    def mouse(flag, *_):
        if flag == 2:
            open(held, 'w').close()
            post(0x201, 1, last)
        elif flag == 4:
            if os.path.exists(held):
                os.remove(held)
            post(0x202, 0, last)
        elif flag == 0x800:
            # Flutter asks where the real mouse is, which is somewhere else.
            key('up' if _[2].value > 0 else 'down')

    def key(name):
        code = KEYS.get(name) or ord(name)
        scan = user.MapVirtualKeyW(code, 0) << 16 | (0x1000000 if 0x25 <= code <= 0x28 else 0) | 1
        post(0x100, code, scan)
        time.sleep(.035)
        post(0x101, code, scan | 0xC0000000)
        time.sleep(.035)

    def write(text):
        for letter in text:
            post(0x102, ord(letter), 1)
            time.sleep(.04)
else:
    mouse = user.mouse_event

if word == 'tap':
    to(*args)
    mouse(2, 0, 0, 0, 0)
    time.sleep(.05)
    mouse(4, 0, 0, 0, 0)
elif word == 'move':
    to(*args)
elif word == 'down':
    to(*args)
    mouse(2, 0, 0, 0, 0)
elif word == 'up':
    to(*args)
    mouse(4, 0, 0, 0, 0)
elif word in ('drag', 'pull'):
    x, y, a, b, ms = map(float, args)
    to(x, y)
    mouse(2, 0, 0, 0, 0)
    for i in range(1, 13):
        to(x + (a - x) * i / 12, y + (b - y) * i / 12)
        time.sleep(max(0, ms / 12000 - .04))
    if word == 'drag':
        mouse(4, 0, 0, 0, 0)
elif word == 'scroll':
    to(args[1], args[2])
    mouse(0x800, 0, 0, ctypes.c_long(-120 * int(args[0])), 0)
elif word == 'key':
    key(args[0])
elif word == 'type':
    write(args[0])
elif word == 'keys':
    for _ in range(int(args[1])):
        key(args[0])
        time.sleep(max(0, int(args[2]) / 1000 - .07))
elif word == 'front':
    # The computer of GitHub has a console of its own, which comes in front.
    user.SetWindowPos(wintypes.HWND(window), wintypes.HWND(-1), 0, 0, 0, 0, 3)
    user.SetForegroundWindow(wintypes.HWND(window))
elif word == 'picture':
    from PIL import Image, ImageGrab
    if os.environ.get('CHECK_QUIET'):
        # What the window draws, also behind others.
        gdi = ctypes.windll.gdi32
        for f in (user.GetDC, gdi.CreateCompatibleDC, gdi.CreateCompatibleBitmap, gdi.SelectObject):
            f.restype = ctypes.c_void_p
        box = wintypes.RECT()
        user.GetClientRect(wintypes.HWND(window), ctypes.byref(box))
        w, h = box.right, box.bottom
        screen = ctypes.c_void_p(user.GetDC(None))
        dc = ctypes.c_void_p(gdi.CreateCompatibleDC(screen))
        bitmap = ctypes.c_void_p(gdi.CreateCompatibleBitmap(screen, w, h))
        gdi.SelectObject(dc, bitmap)
        user.PrintWindow(wintypes.HWND(window), dc, 3)
        head = (ctypes.c_uint32 * 10)(40, w, ctypes.c_uint32(-h).value, 1 | 32 << 16)
        bits = ctypes.create_string_buffer(w * h * 4)
        gdi.GetDIBits(dc, bitmap, 0, h, bits, ctypes.byref(head), 0)
        Image.frombuffer('RGB', (w, h), bits, 'raw', 'BGRX', 0, 1).save(args[0])
    else:
        ImageGrab.grab().save(args[0])
else:
    sys.exit(f'unknown: {word}')
