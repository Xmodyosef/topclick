import SwiftUI
import Translation
import UIKit
import AudioToolbox

// MARK: - LTR emoji grid (index 0 always top-left; never mirrors under Arabic RTL)
final class LTREmojiGridLayout: UICollectionViewLayout {
    /// Fixed column count matches 0.1 density and Apple-like LTR reading order.
    var columns: Int = 8
    private var columnCount = 8
    private var itemCount = 0
    private var side: CGFloat = 0
    private var contentHeight: CGFloat = 0
    private var contentWidth: CGFloat = 0

    override var collectionViewContentSize: CGSize {
        CGSize(width: contentWidth, height: contentHeight)
    }

    override func prepare() {
        guard let cv = collectionView else { return }
        contentWidth = max(cv.bounds.width - cv.adjustedContentInset.left - cv.adjustedContentInset.right, 1)
        columnCount = max(columns, 1)
        side = floor(contentWidth / CGFloat(columnCount))
        itemCount = cv.numberOfItems(inSection: 0)
        let rows = itemCount == 0 || side <= 0 ? 0 : (itemCount + columnCount - 1) / columnCount
        contentHeight = CGFloat(rows) * side
    }

    /// Index 0 stays on the left. Attributes are built only for rows that intersect `rect`.
    private func frame(for item: Int) -> CGRect {
        let row = item / columnCount
        let col = item % columnCount
        return CGRect(x: CGFloat(col) * side, y: CGFloat(row) * side, width: side, height: side)
    }

    private func attributes(for item: Int) -> UICollectionViewLayoutAttributes {
        let attrs = UICollectionViewLayoutAttributes(forCellWith: IndexPath(item: item, section: 0))
        attrs.frame = frame(for: item)
        return attrs
    }

    override func layoutAttributesForElements(in rect: CGRect) -> [UICollectionViewLayoutAttributes]? {
        guard itemCount > 0, side > 0, columnCount > 0 else { return [] }
        let first = max(0, Int(floor(rect.minY / side)))
        let last = min((itemCount - 1) / columnCount, Int(floor((rect.maxY - 0.01) / side)))
        guard last >= first else { return [] }
        var out: [UICollectionViewLayoutAttributes] = []
        out.reserveCapacity((last - first + 1) * columnCount)
        for row in first...last {
            let start = row * columnCount
            let end = min(start + columnCount, itemCount)
            for item in start..<end where frame(for: item).intersects(rect) {
                out.append(attributes(for: item))
            }
        }
        return out
    }

    override func layoutAttributesForItem(at indexPath: IndexPath) -> UICollectionViewLayoutAttributes? {
        guard indexPath.item >= 0, indexPath.item < itemCount, side > 0 else { return nil }
        return attributes(for: indexPath.item)
    }

    override func shouldInvalidateLayout(forBoundsChange newBounds: CGRect) -> Bool {
        newBounds.width != (collectionView?.bounds.width ?? newBounds.width)
    }
}
