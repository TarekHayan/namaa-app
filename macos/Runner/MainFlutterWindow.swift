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

    /// Flutter looks for what it knows of the world's writing beside the class of its project,
    /// which is here the app. It would find nothing, and take a whole Arabic word for one letter.
    @objc var ICUDataPath: String? {
      Bundle(for: FlutterDartProject.self).path(forResource: "icudtl.dat", ofType: nil)
    }
  }
#endif

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    #if arch(x86_64)
      let flutterViewController = FlutterViewController(project: IntelProject())
    #else
      let flutterViewController = FlutterViewController()
    #endif

    // The app draws up to the edge, below the three buttons of the Mac. This is not left to
    // `window_manager`: it would also make the window see-through, and the Mac would have to mix
    // the whole of it with what is behind it.
    self.titleVisibility = .hidden
    self.titlebarAppearsTransparent = true
    self.styleMask.insert(.fullSizeContentView)

    self.contentViewController = flutterViewController

    // Opens as large as on Windows and Linux, or as large as the screen allows. The size in
    // `MainMenu.xib` is below the smallest one the app accepts.
    let opening = NSSize(width: 1280, height: 720)
    let room = NSScreen.main?.visibleFrame.size ?? opening
    self.setContentSize(
      NSSize(width: min(opening.width, room.width), height: min(opening.height, room.height)))
    self.center()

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
