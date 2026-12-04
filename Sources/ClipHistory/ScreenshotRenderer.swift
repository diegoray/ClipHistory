import AppKit
import ClipHistoryCore
import SwiftUI

/// Membuat gambar panel & Pengaturan untuk README, dari view yang sama dengan
/// app, berisi contoh data (bukan riwayat user). Dipakai oleh
/// `scripts/make-screenshots.sh`, tidak berjalan saat app dipakai biasa.
@MainActor
enum ScreenshotRenderer {
    static func outputFolder(from arguments: [String]) -> URL? {
        guard let index = arguments.firstIndex(of: "--render-screenshots"),
              arguments.indices.contains(index + 1) else { return nil }
        return URL(fileURLWithPath: arguments[index + 1], isDirectory: true)
    }

    static func renderAll(to folder: URL) async {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for language in AppLanguage.allCases {
            let demo = makeDemo(language: language)
            await render(panelImage(model: demo.panelModel), size: panelCanvasSize,
                         to: folder.appendingPathComponent("panel-\(language.rawValue).png"))
            await render(settingsImage(app: demo.app), size: settingsCanvasSize,
                         to: folder.appendingPathComponent("settings-\(language.rawValue).png"))
            try? FileManager.default.removeItem(at: demo.app.store.directory)
        }
        print("Screenshots: \(folder.path)")
    }

    // MARK: - Contoh data

    private struct Demo {
        let app: AppDelegate
        let panelModel: PanelViewModel
    }

    private static func makeDemo(language: AppLanguage) -> Demo {
        // Pengaturan & riwayat terpisah, agar data user tidak ikut terbaca atau berubah.
        let suite = "local.cliphistory.screenshots.\(language.rawValue)"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        let settings = AppSettings(defaults: defaults)
        settings.language = language

        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("ClipHistoryScreenshots-\(UUID().uuidString)", isDirectory: true)
        let store = HistoryStore(directory: directory)
        let now = Date()
        let id = language == .indonesian
        func ago(_ minutes: Double) -> Date { now.addingTimeInterval(-minutes * 60) }

        store.add(.files(["/Users/demo/Documents/" + (id ? "Laporan Q4.pdf" : "Q4 Report.pdf")]),
                  sourceAppBundleID: "com.apple.finder", now: ago(240))
        let pinned = store.add(.text(id ? "Jl. Jend. Sudirman No. 52, Jakarta Selatan 12190"
                                        : "1 Infinite Loop, Cupertino, CA 95014"),
                               sourceAppBundleID: "com.apple.Notes", now: ago(180))
        store.togglePin(id: pinned.id)
        store.add(.image(sampleImagePNG()), sourceAppBundleID: "com.apple.Preview", now: ago(45))
        store.add(.url("https://github.com/diegoray/ClipHistory"),
                  sourceAppBundleID: "com.apple.Safari", now: ago(12))
        let formatted = id ? "Rapat tim dipindah ke Kamis, 10.00 — jangan lupa bawa laptop."
                           : "Team meeting moved to Thursday, 10 AM — bring your laptop."
        store.add(.text(formatted, rich: RichText(rtf: boldRTF(formatted))),
                  sourceAppBundleID: "com.apple.Notes", now: ago(3))
        store.add(.text("git commit -m \"Add language picker\"\ngit push origin main"),
                  sourceAppBundleID: "com.apple.Terminal", now: ago(0.2))

        let app = AppDelegate(settings: settings, store: store)
        let model = PanelViewModel(store: store, settings: settings)
        model.resetForOpen()
        model.selectedIndex = 1
        return Demo(app: app, panelModel: model)
    }

    private static func boldRTF(_ text: String) -> Data? {
        let string = NSAttributedString(string: text, attributes: [.font: NSFont.boldSystemFont(ofSize: 13)])
        return try? string.data(from: NSRange(location: 0, length: string.length),
                                documentAttributes: [.documentType: NSAttributedString.DocumentType.rtf])
    }

    /// Gambar contoh: langit senja dengan matahari dan bukit.
    private static func sampleImagePNG() -> Data {
        let size = NSSize(width: 640, height: 300)
        let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width), pixelsHigh: Int(size.height),
                                   bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                   colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSGradient(starting: NSColor(calibratedRed: 1.0, green: 0.62, blue: 0.35, alpha: 1),
                   ending: NSColor(calibratedRed: 0.42, green: 0.36, blue: 0.85, alpha: 1))!
            .draw(in: NSRect(origin: .zero, size: size), angle: 90)
        NSColor(calibratedRed: 1, green: 0.9, blue: 0.6, alpha: 1).setFill()
        NSBezierPath(ovalIn: NSRect(x: 420, y: 120, width: 90, height: 90)).fill()
        NSColor(calibratedRed: 0.18, green: 0.2, blue: 0.38, alpha: 1).setFill()
        let hills = NSBezierPath()
        hills.move(to: .zero)
        hills.line(to: NSPoint(x: 0, y: 90))
        hills.curve(to: NSPoint(x: 640, y: 70), controlPoint1: NSPoint(x: 200, y: 180), controlPoint2: NSPoint(x: 420, y: 20))
        hills.line(to: NSPoint(x: 640, y: 0))
        hills.close()
        hills.fill()
        NSGraphicsContext.restoreGraphicsState()
        return rep.representation(using: .png, properties: [:])!
    }

    // MARK: - Tata letak gambar

    private static let panelCanvasSize = NSSize(width: PanelController.panelSize.width + 80,
                                                height: PanelController.panelSize.height + 80)
    private static let settingsCanvasSize = NSSize(width: 580, height: SettingsView.height + 110)

    /// Panel seperti di layar: kartu membulat di atas latar gradasi.
    private static func panelImage(model: PanelViewModel) -> some View {
        ClipboardPanelView(model: model)
            .background(Color(nsColor: .windowBackgroundColor))
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(Color(nsColor: .separatorColor), lineWidth: 0.5))
            .shadow(color: .black.opacity(0.25), radius: 18, y: 8)
            .frame(width: panelCanvasSize.width, height: panelCanvasSize.height)
            .background(canvasBackground)
    }

    /// Jendela Pengaturan dengan title bar sederhana.
    private static func settingsImage(app: AppDelegate) -> some View {
        VStack(spacing: 0) {
            ZStack {
                Text(app.settings.strings.settingsWindowTitle)
                    .font(.system(size: 13, weight: .semibold))
                HStack(spacing: 8) {
                    ForEach([Color.red, .yellow, .green], id: \.self) { color in
                        Circle().fill(color.opacity(0.85)).frame(width: 12, height: 12)
                    }
                    Spacer()
                }
                .padding(.leading, 14)
            }
            .frame(height: 30)
            .frame(maxWidth: .infinity)
            .background(Color(nsColor: .windowBackgroundColor))
            Divider()
            SettingsView(app: app)
                .background(Color(nsColor: .windowBackgroundColor))
        }
        .frame(width: 500)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color(nsColor: .separatorColor), lineWidth: 0.5))
        .shadow(color: .black.opacity(0.25), radius: 18, y: 8)
        .frame(width: settingsCanvasSize.width, height: settingsCanvasSize.height)
        .background(canvasBackground)
    }

    private static var canvasBackground: some View {
        LinearGradient(colors: [Color(red: 0.86, green: 0.90, blue: 1.0), Color(red: 0.93, green: 0.88, blue: 0.99)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    // MARK: - Render

    /// Merender view di jendela tak terlihat lalu menyimpannya sebagai PNG @2x.
    private static func render(_ view: some View, size: NSSize, to url: URL) async {
        let hosting = NSHostingView(rootView: view.environment(\.colorScheme, .light))
        hosting.frame = NSRect(origin: .zero, size: size)
        let window = KeyableWindow(contentRect: NSRect(origin: NSPoint(x: -10_000, y: -10_000), size: size),
                                   styleMask: [.borderless], backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: .aqua)
        window.contentView = hosting
        // Jendela aktif, agar toggle & tab tampil berwarna, bukan abu-abu.
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        // Beri SwiftUI waktu untuk tata letak, gambar, dan thumbnail.
        try? await Task.sleep(for: .milliseconds(700))
        hosting.layoutSubtreeIfNeeded()
        hosting.display()

        let scale: CGFloat = 2
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width * scale),
                                         pixelsHigh: Int(size.height * scale), bitsPerSample: 8,
                                         samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                                         colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return }
        rep.size = size
        hosting.cacheDisplay(in: hosting.bounds, to: rep)
        window.orderOut(nil)
        if let png = rep.representation(using: .png, properties: [:]) {
            try? png.write(to: url, options: .atomic)
        }
    }
}

/// Jendela tanpa border yang bisa menjadi jendela aktif.
private final class KeyableWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}
