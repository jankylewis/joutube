import AppKit

/// The bar above the page: back, forward, home, reload, search, and the two switches.
final class TopBar: NSView {
    enum Action { case back, forward, home, reload, search(String), toggleClean, toggleFloat, fullPage }
    static let height: CGFloat = 40

    var onAction: ((Action) -> Void)?
    let search = NSSearchField()
    private lazy var back = PixelButton("<", tip: "Back (Cmd+[)") { [weak self] in self?.onAction?(.back) }
    private lazy var forward = PixelButton(">", tip: "Forward (Cmd+])") { [weak self] in self?.onAction?(.forward) }
    private lazy var home = PixelButton("HOME", tip: "Home (Cmd+Shift+H)") { [weak self] in self?.onAction?(.home) }
    private lazy var reload = PixelButton("R", tip: "Reload (Cmd+R)") { [weak self] in self?.onAction?(.reload) }
    private lazy var fullPage = PixelButton("FULL PAGE", tip: "Open YouTube's own page for this video (Cmd+Shift+O)") {
        [weak self] in self?.onAction?(.fullPage)
    }
    private lazy var clean = PixelButton("CLEAN", tip: "Clean player: play videos in the embedded player (Cmd+Shift+C)") {
        [weak self] in self?.onAction?(.toggleClean)
    }
    private lazy var pin = PixelButton("PIN", tip: "Float on top of other windows (Cmd+Shift+P)") {
        [weak self] in self?.onAction?(.toggleFloat)
    }

    override init(frame: NSRect) {
        super.init(frame: frame)
        search.placeholderString = "Search YouTube or paste a video link"
        search.sendsWholeSearchString = true
        search.target = self
        search.action = #selector(submit)
        search.font = NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)
        let row = NSStackView(views: [back, forward, home, reload, search, fullPage, clean, pin])
        row.orientation = .horizontal
        row.spacing = 6
        row.translatesAutoresizingMaskIntoConstraints = false
        search.setContentHuggingPriority(.defaultLow, for: .horizontal)
        addSubview(row)
        NSLayoutConstraint.activate([
            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 10),
            row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -10),
            row.centerYAnchor.constraint(equalTo: centerYAnchor),
            search.widthAnchor.constraint(greaterThanOrEqualToConstant: 160),
        ])
        setPlayerMode(false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("not used") }

    @objc private func submit() {
        let text = search.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if !text.isEmpty { onAction?(.search(text)) }
    }

    /// In the player, "<" closes it and FULL PAGE appears; forward has nothing to go to.
    func setPlayerMode(_ on: Bool) {
        fullPage.isHidden = !on
        forward.isHidden = on
        back.toolTip = on ? "Close the player (Cmd+[)" : "Back (Cmd+[)"
    }

    func show(clean isClean: Bool, floating: Bool) {
        clean.isOn = isClean
        pin.isOn = floating
    }

    override func draw(_ dirtyRect: NSRect) {
        Pixel.bar.setFill()
        bounds.fill()
        Pixel.accent.setFill()
        NSRect(x: 0, y: 0, width: bounds.width, height: 2).fill()
    }
}
