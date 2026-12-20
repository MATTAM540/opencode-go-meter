import AppKit
import SwiftUI
import XCTest
@testable import OpenCodeGoMeter

final class ScreenshotRendererTests: XCTestCase {
    @MainActor
    func testRenderScreenshots() throws {
        guard let outputDirectory = ProcessInfo.processInfo.environment["RENDER_SCREENSHOTS_DIR"],
              !outputDirectory.isEmpty else {
            throw XCTSkip("Set RENDER_SCREENSHOTS_DIR to regenerate README screenshots.")
        }

        let directory = URL(fileURLWithPath: outputDirectory, isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let metadata = try AppMetadata.load()
        let now = Date()
        let data = SampleData.make(now: now)

        NSApplication.shared.setActivationPolicy(.prohibited)

        for language in [AppLanguage.english, .turkish] {
            let model = UsageModel(
                previewData: data,
                language: language,
                lastUpdated: now.addingTimeInterval(-42),
                shortVersion: metadata.shortVersion,
                buildVersion: metadata.buildVersion
            )
            let view = ScreenshotPanel(model: model, language: language)
            let png = try renderPNG(view)
            let filename = language == .english ? "panel-en.png" : "panel-tr.png"
            try png.write(to: directory.appendingPathComponent(filename))
        }
    }

    @MainActor
    private func renderPNG<V: View>(_ view: V) throws -> Data {
        let hosting = NSHostingView(rootView: view)
        let size = hosting.fittingSize
        hosting.frame = NSRect(origin: .zero, size: size)
        hosting.appearance = NSAppearance(named: .aqua)

        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.isOpaque = false
        window.backgroundColor = .clear
        window.appearance = NSAppearance(named: .aqua)
        window.contentView = hosting
        window.setFrameOrigin(NSPoint(x: -5000, y: -5000))
        window.orderFrontRegardless()

        hosting.layoutSubtreeIfNeeded()
        window.displayIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.25))

        guard let representation = hosting.bitmapImageRepForCachingDisplay(in: hosting.bounds) else {
            window.orderOut(nil)
            throw RenderError.noBitmap
        }
        hosting.cacheDisplay(in: hosting.bounds, to: representation)
        window.orderOut(nil)

        guard let png = representation.representation(using: .png, properties: [:]) else {
            throw RenderError.encodingFailed
        }
        return png
    }
}

private enum RenderError: Error {
    case noBitmap
    case encodingFailed
    case missingMetadata
}

private enum AppMetadata {
    static func load() throws -> (shortVersion: String, buildVersion: String) {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let data = try Data(contentsOf: root.appendingPathComponent("Resources/Info.plist"))
        guard let plist = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let shortVersion = plist["CFBundleShortVersionString"] as? String,
              let buildVersion = plist["CFBundleVersion"] as? String else {
            throw RenderError.missingMetadata
        }
        return (shortVersion, buildVersion)
    }
}

private enum SampleData {
    static func make(now: Date) -> UsageData {
        func reset(after interval: TimeInterval) -> Double {
            now.addingTimeInterval(interval).timeIntervalSince1970 * 1_000
        }

        let monthlyReset = reset(after: 12 * 86_400 + 6 * 3_600)

        return UsageData(
            workspace: Workspace(
                id: "ws_demo",
                name: "Demo Workspace",
                usageURL: "https://opencode.ai/console"
            ),
            go: GoUsage(
                rolling: UsageMeter(
                    percent: 18,
                    limited: false,
                    resetsAt: reset(after: 3 * 3_600 + 12 * 60)
                ),
                weekly: UsageMeter(
                    percent: 64,
                    limited: false,
                    resetsAt: reset(after: 4 * 86_400 + 5 * 3_600)
                ),
                monthly: UsageMeter(
                    percent: 81,
                    limited: false,
                    resetsAt: monthlyReset
                )
            ),
            budgets: [
                UsageBudget(
                    id: "budget_demo",
                    limit: 50,
                    spent: 12.40,
                    scope: "workspace",
                    per: "model",
                    coverage: "all",
                    resetsAt: monthlyReset
                )
            ]
        )
    }
}

private struct ScreenshotPanel: View {
    @ObservedObject var model: UsageModel
    let language: AppLanguage

    var body: some View {
        MenuContent(model: model)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color(red: 0.95, green: 0.95, blue: 0.96))
            )
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(Color.black.opacity(0.12), lineWidth: 0.5)
            )
            .shadow(color: .black.opacity(0.18), radius: 12, x: 0, y: 4)
            .environment(\.colorScheme, .light)
            .environment(\.locale, language.locale)
            .padding(20)
    }
}
