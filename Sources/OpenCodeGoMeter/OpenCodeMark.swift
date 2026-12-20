import AppKit

enum OpenCodeMark {
    /// The OpenCode mark (240x300) drawn as a template image for the menu bar.
    static func image(height: CGFloat = 15) -> NSImage {
        let aspect = 240.0 / 300.0
        let size = NSSize(
            width: (height * aspect * 10).rounded() / 10,
            height: height
        )

        let image = NSImage(size: size, flipped: false) { rect in
            guard let context = NSGraphicsContext.current?.cgContext else {
                return false
            }

            let scale = min(rect.width / 240.0, rect.height / 300.0)
            let dx = (rect.width - 240.0 * scale) / 2.0
            let dy = (rect.height - 300.0 * scale) / 2.0

            context.saveGState()
            context.translateBy(x: dx, y: dy)
            context.scaleBy(x: scale, y: scale)
            context.setFillColor(NSColor.black.cgColor)

            // Outer frame with the 120x180 opening cut out.
            context.addRect(CGRect(x: 0, y: 0, width: 240, height: 300))
            context.addRect(CGRect(x: 60, y: 60, width: 120, height: 180))
            context.fillPath(using: .evenOdd)

            // Lower part of the opening: the "screen" (flipped to match the brand).
            context.fill(CGRect(x: 60, y: 60, width: 120, height: 120))

            context.restoreGState()
            return true
        }

        image.isTemplate = true
        return image
    }
}
