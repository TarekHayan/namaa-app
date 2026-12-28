"""The mouse and the keyboard of Windows, inside the window of the app."""
import ctypes
import sys
import time
from ctypes import wintypes

user = ctypes.windll.user32
user.SetProcessDPIAware()
user.FindWindowW.restype = wintypes.HWND
word, args = sys.argv[1], sys.argv[2:]
window = user.FindWindowW(None, 'Namaa')
if not window:
    sys.exit('the app has no window')

KEYS = {'space': 0x20, 'enter': 0x0D, 'left': 0x25, 'up': 0x26, 'right': 0x27, 'down': 0x28}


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


if word == 'tap':
    to(*args)
    user.mouse_event(2, 0, 0, 0, 0)
    time.sleep(.05)
    user.mouse_event(4, 0, 0, 0, 0)
elif word == 'move':
    to(*args)
elif word == 'down':
    to(*args)
    user.mouse_event(2, 0, 0, 0, 0)
elif word == 'up':
    to(*args)
    user.mouse_event(4, 0, 0, 0, 0)
elif word == 'drag':
    x, y, a, b, ms = map(float, args)
    to(x, y)
    user.mouse_event(2, 0, 0, 0, 0)
    for i in range(1, 13):
        to(x + (a - x) * i / 12, y + (b - y) * i / 12)
        time.sleep(max(0, ms / 12000 - .04))
    user.mouse_event(4, 0, 0, 0, 0)
elif word == 'scroll':
    to(args[1], args[2])
    user.mouse_event(0x800, 0, 0, ctypes.c_long(-120 * int(args[0])), 0)
elif word == 'key':
    key(args[0])
elif word == 'keys':
    for _ in range(int(args[1])):
        key(args[0])
        time.sleep(max(0, int(args[2]) / 1000 - .07))
elif word == 'front':
    user.SetForegroundWindow(wintypes.HWND(window))
elif word == 'picture':
    from PIL import ImageGrab
    ImageGrab.grab().save(args[0])
else:
    sys.exit(f'unknown: {word}')
