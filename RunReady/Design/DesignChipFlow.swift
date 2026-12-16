import SwiftUI

/// Lays chips out in rows and wraps to a new row when the next one does not fit, so chips never clip at large sizes.
struct DesignChipFlow: Layout {
    /// `DesignSpace.s`, copied because `Layout` requirements are nonisolated and the token namespace is main-actor.
    private nonisolated var gap: CGFloat { 8 }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        return CGSize(
            width: proposal.width ?? rows.map(\.width).max() ?? 0,
            height: rows.reduce(0) { $0 + $1.height } + CGFloat(max(rows.count - 1, 0)) * gap)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var rowTop = bounds.minY
        for row in arrange(width: bounds.width, subviews: subviews) {
            var columnLeft = bounds.minX
            for item in row.items {
                let origin = CGPoint(x: columnLeft, y: rowTop)
                subviews[item.index].place(at: origin, proposal: ProposedViewSize(item.size))
                columnLeft += item.size.width + gap
            }
            rowTop += row.height + gap
        }
    }

    private struct Row {
        var items: [(index: Int, size: CGSize)] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrange(width: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = []
        var row = Row()
        for index in subviews.indices {
            var size = subviews[index].sizeThatFits(.unspecified)
            // A chip wider than the row is limited to the row width, so its text wraps inside the capsule.
            if size.width > width {
                size = subviews[index].sizeThatFits(ProposedViewSize(width: width, height: nil))
            }
            let needed = row.items.isEmpty ? size.width : row.width + gap + size.width
            if needed > width, !row.items.isEmpty {
                rows.append(row)
                row = Row()
            }
            row.width = row.items.isEmpty ? size.width : row.width + gap + size.width
            row.height = max(row.height, size.height)
            row.items.append((index, size))
        }
        if !row.items.isEmpty { rows.append(row) }
        return rows
    }
}
