import Cocoa
import FlutterMacOS

#if arch(x86_64)
  /// Flutter draws with Impeller, which counts on the graphics of Apple's own chips. On a Mac with
  /// an Intel chip it stutters as soon as the window is large, and glass more than doubles its
  /// work. Skia, the engine before it, draws the same picture there in a fraction of the time.
  private class IntelProject: FlutterDartProject {
    /// Overrides a getter that Flutter keeps to itself. `FLTEnableImpeller` in `Info.plist` does
    /// the same, but for every Mac.
    @objc var enableImpeller: Bool { false }
  }
#endif

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    #if arch(x86_64)
      let flutterViewController = FlutterViewController(project: IntelProject())
    #else
      let flutterViewController = FlutterViewController()
    #endif
    let windowFrame = self.frame

    // The app draws up to the edge, below the three buttons of the Mac. This is not left to
    // `window_manager`: it would also make the window see-through, and the Mac would have to mix
    // the whole of it with what is behind it.
    self.titleVisibility = .hidden
    self.titlebarAppearsTransparent = true
    self.styleMask.insert(.fullSizeContentView)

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
