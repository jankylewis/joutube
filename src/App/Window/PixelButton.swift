import AppKit

/// Colours and font of the pixel look, shared by the bar and its buttons.
enum Pixel {
    static let bar = NSColor(srgbRed: 0.09, green: 0.09, blue: 0.11, alpha: 1)
    static let button = NSColor(srgbRed: 0.15, green: 0.15, blue: 0.17, alpha: 1)
    static let hover = NSColor(srgbRed: 0.22, green: 0.22, blue: 0.25, alpha: 1)
    static let edge = NSColor(srgbRed: 0.03, green: 0.03, blue: 0.04, alpha: 1)
    /// The red of the headphones in the icon.
    static let accent = NSColor(srgbRed: 0.83, green: 0.16, blue: 0.20, alpha: 1)
    static let text = NSColor(srgbRed: 0.93, green: 0.93, blue: 0.95, alpha: 1)
    static let font = NSFont.monospacedSystemFont(ofSize: 12, weight: .bold)
}

/// A square, flat button with a hard 2 px edge. `isOn` paints it in the accent colour.
final class PixelButton: NSButton {
    var isOn = false { didSet { needsDisplay = true } }
    private var hovering = false { didSet { needsDisplay = true } }
    private let run: () -> Void

    init(_ title: String, tip: String, run: @escaping () -> Void) {
        self.run = run
        super.init(frame: .zero)
        self.title = title
        toolTip = tip
        isBordered = false
        target = self
        action = #selector(fire)
        setAccessibilityLabel(tip)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    @objc private func fire() { run() }

    override var intrinsicContentSize: NSSize {
        let width = (title as NSString).size(withAttributes: [.font: Pixel.font]).width
        return NSSize(width: ceil(width) + 20, height: 26)
    }

    override func draw(_ dirtyRect: NSRect) {
        let fill = isOn ? Pixel.accent : (hovering || isHighlighted ? Pixel.hover : Pixel.button)
        Pixel.edge.setFill()
        bounds.fill()
        fill.setFill()
        bounds.insetBy(dx: 2, dy: 2).fill()
        let attributes: [NSAttributedString.Key: Any] = [.font: Pixel.font, .foregroundColor: Pixel.text]
        let size = (title as NSString).size(withAttributes: attributes)
        let origin = NSPoint(x: (bounds.width - size.width) / 2, y: (bounds.height - size.height) / 2)
        (title as NSString).draw(at: origin, withAttributes: attributes)
    }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach(removeTrackingArea)
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseEnteredAndExited, .activeInActiveApp],
                                       owner: self, userInfo: nil))
    }

    override func mouseEntered(with event: NSEvent) { hovering = true }
    override func mouseExited(with event: NSEvent) { hovering = false }
}
