import AppKit

/// The row of tabs under the top bar: one chip per tab (title and a close cross) and a `+`.
/// Chips share the width equally, at most 220 pt each.
final class TabBar: NSView {
    static let height: CGFloat = 30
    var onSelect: ((Int) -> Void)?
    var onClose: ((Int) -> Void)?
    var onNew: (() -> Void)?

    private let row = NSStackView()
    private lazy var plus = PixelButton("+", tip: "New tab (Cmd+T)") { [weak self] in self?.onNew?() }

    override init(frame: NSRect) {
        super.init(frame: frame)
        row.orientation = .horizontal
        row.spacing = 4
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            row.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor, constant: -10),
            row.topAnchor.constraint(equalTo: topAnchor, constant: 3),
            row.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -3),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    func show(titles: [String], selected: Int) {
        row.arrangedSubviews.forEach { $0.removeFromSuperview() }
        var first: TabChip?
        for (index, title) in titles.enumerated() {
            let chip = TabChip(title: title, selected: index == selected)
            chip.onSelect = { [weak self] in self?.onSelect?(index) }
            chip.onClose = { [weak self] in self?.onClose?(index) }
            row.addArrangedSubview(chip)
            chip.heightAnchor.constraint(equalTo: row.heightAnchor).isActive = true
            chip.widthAnchor.constraint(lessThanOrEqualToConstant: 220).isActive = true
            chip.widthAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
            let wide = chip.widthAnchor.constraint(equalToConstant: 220)
            wide.priority = .defaultLow
            wide.isActive = true
            if let first { chip.widthAnchor.constraint(equalTo: first.widthAnchor).isActive = true }
            first = first ?? chip
        }
        row.addArrangedSubview(plus)
    }

    override func draw(_ dirtyRect: NSRect) {
        Pixel.edge.setFill()
        bounds.fill()
    }
}

/// One tab in the row. Click = show it; click on the cross or middle-click = close it.
final class TabChip: NSView {
    var onSelect: (() -> Void)?
    var onClose: (() -> Void)?
    private let title: String
    private let selected: Bool

    init(title: String, selected: Bool) {
        self.title = title
        self.selected = selected
        super.init(frame: .zero)
        toolTip = title
        setAccessibilityRole(.button)
        setAccessibilityLabel(title)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    private var crossRect: NSRect { NSRect(x: bounds.maxX - 20, y: 0, width: 20, height: bounds.height) }

    override func draw(_ dirtyRect: NSRect) {
        (selected ? Pixel.hover : Pixel.button).setFill()
        bounds.fill()
        if selected {
            Pixel.accent.setFill()
            NSRect(x: 0, y: bounds.maxY - 2, width: bounds.width, height: 2).fill()
        }
        let style = NSMutableParagraphStyle()
        style.lineBreakMode = .byTruncatingTail
        let color = selected ? Pixel.text : Pixel.text.withAlphaComponent(0.6)
        let attributes: [NSAttributedString.Key: Any] = [.font: Pixel.font, .foregroundColor: color, .paragraphStyle: style]
        let height = (title as NSString).size(withAttributes: attributes).height
        let textRect = NSRect(x: 8, y: (bounds.height - height) / 2, width: max(0, bounds.width - 30), height: height)
        (title as NSString).draw(with: textRect, options: [.usesLineFragmentOrigin, .truncatesLastVisibleLine],
                                 attributes: attributes)
        let cross = "x" as NSString
        let size = cross.size(withAttributes: attributes)
        cross.draw(at: NSPoint(x: crossRect.midX - size.width / 2, y: (bounds.height - size.height) / 2),
                   withAttributes: attributes)
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil)
        if crossRect.contains(point) { onClose?() } else { onSelect?() }
    }

    override func otherMouseDown(with event: NSEvent) {
        if event.buttonNumber == 2 { onClose?() }
    }
}
