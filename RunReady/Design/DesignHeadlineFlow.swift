import SwiftUI

/// Lays the words of a headline out one per line, `lineGap` apart (a negative gap pulls the lines together). At
/// `progress` below 1 each word is nearer its place in a one-line title, set at the same size, so a title that
/// the container shrinks to the title's size lines up with it word for word. The size it reports is always the
/// stacked one, so the layout around it never changes. The last subview only measures a space and is not drawn.
struct DesignHeadlineFlow: Layout {
    var lineGap: CGFloat
    var progress: CGFloat = 1

    var animatableData: CGFloat {
        get { progress }
        set { progress = newValue }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = words(subviews).map { $0.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil)) }
        let gaps = lineGap * CGFloat(max(sizes.count - 1, 0))
        return CGSize(width: sizes.map(\.width).max() ?? 0, height: sizes.map(\.height).reduce(0, +) + gaps)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let space = subviews.last?.sizeThatFits(.unspecified).width ?? 0
        // A word drops to its line first and then slides back to the edge, so it never passes through the word
        // above it. Past 1 (a bounce) both go on in step.
        let sideways = pow(min(progress, 1), 3) + max(progress - 1, 0)
        var stackedY = bounds.minY
        var lineX = bounds.minX
        for subview in words(subviews) {
            let size = subview.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
            let point = CGPoint(
                x: lineX + (bounds.minX - lineX) * sideways,
                y: bounds.minY + (stackedY - bounds.minY) * progress)
            subview.place(at: point, anchor: .topLeading, proposal: ProposedViewSize(size))
            stackedY += size.height + lineGap
            lineX += size.width + space
        }
        subviews.last?.place(at: bounds.origin, anchor: .topLeading, proposal: .zero)
    }

    private func words(_ subviews: Subviews) -> [LayoutSubview] {
        Array(subviews.dropLast())
    }
}
