import AppKit

/// The readout is a separate sibling, so adjusting this view's alpha changes only the material.
@MainActor
enum OrbBackdrop {
    static func make() -> NSView {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            return OrbGlassView(frame: .zero)
        }
        #endif
        return OrbBlurView(frame: .zero)
    }

    static func usesLiquidGlass(_ view: NSView) -> Bool {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            return view is NSGlassEffectView
        }
        #endif
        return false
    }
}

#if compiler(>=6.2)
@available(macOS 26.0, *)
private final class OrbGlassView: NSGlassEffectView {
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        style = .regular
        cornerRadius = min(frameRect.width, frameRect.height) / 2
        setAccessibilityElement(false)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func setFrameSize(_ size: NSSize) {
        super.setFrameSize(size)
        cornerRadius = min(size.width, size.height) / 2
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}
#endif

/// Desktop blur behind the orb body, clipped to the disc. `.hudWindow` in dark appearances, `.popover` in light.
final class OrbBlurView: NSVisualEffectView {
    /// Keeps the antialiased blur edge just inside the body's own edge so no halo shows.
    private static let edgeInset: CGFloat = 0.5
    private var maskSize: NSSize = .zero

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        blendingMode = .behindWindow
        state = .active
        isEmphasized = false
        updateMaterial()
        updateMask()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        updateMaterial()
    }

    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        updateMask()
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func isAccessibilityElement() -> Bool { false }

    private func updateMaterial() {
        let dark = effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let next: NSVisualEffectView.Material = dark ? .hudWindow : .popover
        if material != next { material = next }
    }

    private func updateMask() {
        let size = bounds.size
        guard size != maskSize, size.width > 0, size.height > 0 else { return }
        maskSize = size
        let inset = Self.edgeInset
        maskImage = NSImage(size: size, flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(ovalIn: rect.insetBy(dx: inset, dy: inset)).fill()
            return true
        }
    }
}
