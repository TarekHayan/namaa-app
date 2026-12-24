import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    let channel = FlutterMethodChannel(
      name: "namaa/app_icon",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    channel.setMethodCallHandler { call, result in
      guard call.method == "set" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let data = (call.arguments as? FlutterStandardTypedData)?.data,
        let image = NSImage(data: data)
      else {
        result(FlutterError(code: "icon_not_set", message: "Not an image", details: nil))
        return
      }
      NSApp.applicationIconImage = MainFlutterWindow.dockTile(image)
      result(nil)
    }

    super.awakeFromNib()
  }

  /// Fits a square picture to the rounded tile macOS uses for Dock icons.
  private static func dockTile(_ image: NSImage) -> NSImage {
    NSImage(size: NSSize(width: 512, height: 512), flipped: false) { bounds in
      let tile = bounds.insetBy(dx: 50, dy: 50)
      NSBezierPath(roundedRect: tile, xRadius: 92, yRadius: 92).addClip()
      image.draw(in: tile)
      return true
    }
  }
}
