// The mouse and the keyboard of a Mac, inside the window of the app.
import AppKit

let args = Array(CommandLine.arguments.dropFirst())
let word = args[0]
func n(_ i: Int) -> Double { Double(args[i])! }

let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]]
guard
  let ours = windows.first(where: {
    ($0[kCGWindowOwnerName as String] as? String)?.lowercased() == "namaa"
      && $0[kCGWindowLayer as String] as? Int == 0
  })
else {
  print("the app has no window")
  exit(1)
}
let window = CGRect(dictionaryRepresentation: ours[kCGWindowBounds as String] as! CFDictionary)!
let source = CGEventSource(stateID: .hidSystemState)

func at(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: window.minX + x, y: window.minY + y) }
func pause(_ ms: Double) { usleep(UInt32(ms * 1000)) }
func mouse(_ type: CGEventType, _ to: CGPoint) {
  let event = CGEvent(mouseEventSource: source, mouseType: type, mouseCursorPosition: to, mouseButton: .left)!
  event.setIntegerValueField(.mouseEventClickState, value: 1)
  event.post(tap: .cghidEventTap)
}
let codes: [String: CGKeyCode] = [
  "tab": 48, "esc": 53, "space": 49, "enter": 36, "backspace": 51, "up": 126, "down": 125, "left": 123, "right": 124,
  "1": 18, "2": 19, "3": 20, "4": 21, "5": 23, "6": 22, "7": 26, "8": 28,
]
func key(_ name: String) {
  for down in [true, false] {
    let event = CGEvent(keyboardEventSource: source, virtualKey: codes[name]!, keyDown: down)!
    event.flags = []
    event.post(tap: .cghidEventTap)
    pause(35)
  }
}

switch word {
case "tap":
  mouse(.mouseMoved, at(n(1), n(2)))
  pause(40)
  mouse(.leftMouseDown, at(n(1), n(2)))
  pause(50)
  mouse(.leftMouseUp, at(n(1), n(2)))
case "move":
  mouse(CGEventSource.buttonState(.hidSystemState, button: .left) ? .leftMouseDragged : .mouseMoved, at(n(1), n(2)))
case "down":
  mouse(.mouseMoved, at(n(1), n(2)))
  pause(40)
  mouse(.leftMouseDown, at(n(1), n(2)))
case "up":
  mouse(.leftMouseDragged, at(n(1), n(2)))
  pause(40)
  mouse(.leftMouseUp, at(n(1), n(2)))
case "drag", "pull":
  mouse(.mouseMoved, at(n(1), n(2)))
  pause(40)
  mouse(.leftMouseDown, at(n(1), n(2)))
  for i in 1...20 {
    let t = Double(i) / 20
    mouse(.leftMouseDragged, at(n(1) + (n(3) - n(1)) * t, n(2) + (n(4) - n(2)) * t))
    pause(n(5) / 20)
  }
  if word == "drag" { mouse(.leftMouseUp, at(n(3), n(4))) }
case "scroll":
  mouse(.mouseMoved, at(n(2), n(3)))
  pause(40)
  CGEvent(scrollWheelEvent2Source: source, units: .pixel, wheelCount: 1, wheel1: Int32(-n(1) * 100), wheel2: 0, wheel3: 0)!
    .post(tap: .cghidEventTap)
case "key":
  key(args[1])
case "type":
  for letter in args[1] {
    for down in [true, false] {
      let event = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: down)!
      event.flags = []
      var units = Array(String(letter).utf16)
      event.keyboardSetUnicodeString(stringLength: units.count, unicodeString: &units)
      event.post(tap: .cghidEventTap)
      pause(25)
    }
  }
case "keys":
  for _ in 0..<Int(args[2])! {
    key(args[1])
    pause(n(3) - 70)
  }
case "buttons":
  let app = AXUIElementCreateApplication(ours[kCGWindowOwnerPID as String] as! pid_t)
  func read(_ of: AXUIElement, _ name: String) -> CFTypeRef? {
    var value: CFTypeRef?
    AXUIElementCopyAttributeValue(of, name as CFString, &value)
    return value
  }
  guard let main = (read(app, kAXWindowsAttribute) as? [AXUIElement])?.first else {
    print("the window cannot be read")
    exit(1)
  }
  let all = [kAXCloseButtonAttribute, kAXMinimizeButtonAttribute, kAXZoomButtonAttribute].map { name -> String in
    let button = read(main, name) as! AXUIElement
    var place = CGPoint.zero
    var size = CGSize.zero
    AXValueGetValue(read(button, kAXPositionAttribute) as! AXValue, .cgPoint, &place)
    AXValueGetValue(read(button, kAXSizeAttribute) as! AXValue, .cgSize, &size)
    return "\(place.x - window.minX) \(place.y - window.minY) \(size.width) \(size.height)"
  }
  print(all.joined(separator: ","))
default:
  print("unknown: \(word)")
  exit(1)
}
pause(20)
