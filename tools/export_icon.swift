import SwiftUI
import AppKit

/// Compile with ShopListLogo.swift; no third-party tooling or screenshot cropping.
@main
struct ExportIcon {
    @MainActor static func main() throws {
        let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        let catalog = root.appendingPathComponent("ShopList/Resources/Assets.xcassets")
        func color(_ name: String, dark: Bool = false) throws -> Color {
            let data = try Data(contentsOf: catalog.appendingPathComponent("\(name).colorset/Contents.json"))
            let json = try JSONSerialization.jsonObject(with: data) as! [String: Any]
            let entries = json["colors"] as! [[String: Any]]
            let value = entries[dark ? 1 : 0]["color"] as! [String: Any]
            let c = value["components"] as! [String: String]
            return Color(.sRGB, red: Double(c["red"]!)!, green: Double(c["green"]!)!, blue: Double(c["blue"]!)!, opacity: 1)
        }
        let primary = try color("ThemePrimary")
        let cream = try color("ThemeBackground")
        let icon = ZStack {
            cream
            ShopListLogo(ink: primary, face: cream).frame(width: 700, height: 700)
        }.frame(width: 1024, height: 1024)
        try render(icon, to: catalog.appendingPathComponent("AppIcon.appiconset/AppIcon.png"), opaque: true)
        try writeManifest([
            "images": [["filename": "AppIcon.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"]],
            "info": ["author": "xcode", "version": 1]
        ], to: catalog.appendingPathComponent("AppIcon.appiconset/Contents.json"))
        for dark in [false, true] {
            let logo = ShopListLogo(ink: try color("ThemePrimary", dark: dark), face: try color("ThemeBackground", dark: dark))
                .frame(width: 360, height: 360)
            try render(logo, to: catalog.appendingPathComponent("LaunchLogo.imageset/\(dark ? "LogoDark" : "LogoLight").png"), opaque: false)
        }
        try writeManifest([
            "images": [
                ["filename": "LogoLight.png", "idiom": "universal", "scale": "3x"],
                ["filename": "LogoDark.png", "idiom": "universal", "scale": "3x", "appearances": [["appearance": "luminosity", "value": "dark"]]]
            ], "info": ["author": "xcode", "version": 1]
        ], to: catalog.appendingPathComponent("LaunchLogo.imageset/Contents.json"))
        print("Exported 1024px app icon and adaptive launch logos")
    }

    @MainActor private static func render<V: View>(_ view: V, to url: URL, opaque: Bool) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let renderer = ImageRenderer(content: view.environment(\.colorScheme, .light))
        renderer.scale = 1
        renderer.isOpaque = opaque
        guard let image = renderer.cgImage,
              let png = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else {
            throw NSError(domain: "IconExport", code: 1, userInfo: [NSLocalizedDescriptionKey: "SwiftUI could not render the icon."])
        }
        try png.write(to: url)
    }

    private static func writeManifest(_ value: [String: Any], to url: URL) throws {
        let data = try JSONSerialization.data(withJSONObject: value, options: [.prettyPrinted, .sortedKeys])
        try data.write(to: url)
    }
}
