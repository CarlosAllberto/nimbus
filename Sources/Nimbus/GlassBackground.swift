import AppKit
import SwiftUI

/// An `NSVisualEffectView` HUD material, or a flat opaque fill when the user
/// has Reduce Transparency on. Both share the same corner radius and hairline
/// border.
///
/// Not Liquid Glass (`.glassEffect`): it fades to a grey inactive look
/// whenever the panel loses key (a click elsewhere, a permission prompt), and
/// neither `controlActiveState`, `appearsActive` nor overriding `isKeyWindow`
/// stops it. `NSVisualEffectView` with `state = .active` stays put.
///
/// How dark the glass renders. `.standard` is the current look everywhere;
/// `.prominent` is a deeper, more opaque pane — the Spotlight search card and
/// Quick Drop card sit over busy content (a web page, another app's window),
/// and a faint pane there reads as "floating widget" instead of "search box".
/// The default preserves every existing call site, which all want `.standard`.
enum GlassBackgroundStyle {
    case standard
    case prominent
}

struct GlassBackground: View {
    var cornerRadius: CGFloat = 20
    /// Sides whose corners are square, e.g. a card flush against a screen edge.
    var flatSides: Edge.Set = []
    var style: GlassBackgroundStyle = .standard

    static func shape(cornerRadius: CGFloat, flatSides: Edge.Set) -> UnevenRoundedRectangle {
        func radius(_ a: Edge.Set, _ b: Edge.Set) -> CGFloat {
            flatSides.contains(a) || flatSides.contains(b) ? 0 : cornerRadius
        }
        return UnevenRoundedRectangle(
            topLeadingRadius: radius(.top, .leading),
            bottomLeadingRadius: radius(.bottom, .leading),
            bottomTrailingRadius: radius(.bottom, .trailing),
            topTrailingRadius: radius(.top, .trailing),
            style: .continuous
        )
    }

    private var shape: UnevenRoundedRectangle { Self.shape(cornerRadius: cornerRadius, flatSides: flatSides) }

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        if reduceTransparency {
            shape
                .fill(Color(nsColor: .windowBackgroundColor))
                .overlay {
                    shape
                        .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
                }
        } else {
            VisualEffectSurface(shape: shape, style: style)
        }
    }
}

private struct VisualEffectSurface: View {
    let shape: UnevenRoundedRectangle
    let style: GlassBackgroundStyle

    /// `.prominent` uses a darker material plus a low-opacity black backing so
    /// the pane reads as a deeper surface.
    private var material: NSVisualEffectView.Material {
        switch style {
        case .standard: return .hudWindow
        case .prominent: return .headerView
        }
    }

    var body: some View {
        ZStack {
            VisualEffectView(material: material, blendingMode: .behindWindow)
                .clipShape(shape)
            if style == .prominent {
                shape
                    .fill(Color.black.opacity(0.10))
                    .clipShape(shape)
            }
        }
        .overlay {
            shape
                .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
        }
    }
}

private struct VisualEffectView: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    let blendingMode: NSVisualEffectView.BlendingMode

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blendingMode
        view.state = .active
        view.isEmphasized = true
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
    }
}
