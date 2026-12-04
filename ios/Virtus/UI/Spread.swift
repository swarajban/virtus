import SwiftUI

/// Two panes side by side on a wide, regular-width window (iPhone Duo opened
/// sideways: 951×669 pt), with the gutter on the fold. Anything narrower, and
/// the open Duo held upright, shows `compact`, the phone layout.
///
/// The decision only reads the size this view is offered, never the size its
/// panes produce, so a resize settles in one pass.
struct Spread<Leading: View, Trailing: View, Compact: View>: View {
    let leading: Leading
    let trailing: Trailing
    let compact: Compact

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    init(@ViewBuilder leading: () -> Leading,
         @ViewBuilder trailing: () -> Trailing,
         @ViewBuilder compact: () -> Compact) {
        self.leading = leading()
        self.trailing = trailing()
        self.compact = compact()
    }

    var body: some View {
        if horizontalSizeClass == .regular {
            GeometryReader { proxy in
                if let gutter = SpreadGutter.frame(in: proxy) {
                    HStack(spacing: 0) {
                        leading.frame(width: gutter.minX)
                        Color.clear.frame(width: gutter.width)
                        trailing.frame(maxWidth: .infinity)
                    }
                } else {
                    compact
                }
            }
        } else {
            compact
        }
    }
}

enum SpreadGutter {
    /// Where the panes part, in the proxy's coordinates, or nil for one column.
    /// On iPhone Duo this is the fold's division region, which the system
    /// reports (inactive) even while the phone lies flat, so bending it into the
    /// book pose moves nothing. Elsewhere the panes part at the middle.
    @MainActor
    static func frame(in proxy: GeometryProxy) -> CGRect? {
        let size = proxy.size
        guard size.width > size.height, size.width >= 700 else { return nil }
        #if compiler(>=6.4) && !PRE_DUO_SDK
        if #available(iOS 27.1, *) {
            let fold = proxy.reservedRegions(kind: .division, options: .includeInactive)
                .map(\.frame)
                .first { $0.height > $0.width && $0.minX > size.width * 0.3 && $0.maxX < size.width * 0.7 }
            if let fold {
                return CGRect(x: fold.minX, y: 0, width: fold.width, height: size.height)
            }
        }
        #endif
        return CGRect(x: size.width / 2 - 12, y: 0, width: 24, height: size.height)
    }
}
