import UIKit

/// Installed after the subclass builds its view, independently of navigation items.
final class JJPageTypeBadge: UILabel {
    init(title: String) {
        super.init(frame: .zero)
        text = title
        font = .boldSystemFont(ofSize: 12)
        textColor = .white
        backgroundColor = UIColor.black.withAlphaComponent(0.72)
        textAlignment = .center
        layer.cornerRadius = 6
        clipsToBounds = true
        isUserInteractionEnabled = false
        accessibilityIdentifier = "page-type-\(title.lowercased())"
        translatesAutoresizingMaskIntoConstraints = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("Use init(title:)")
    }

    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width + 20, height: size.height + 10)
    }

    func install(in hostView: UIView) {
        if superview !== hostView {
            removeFromSuperview()
            hostView.addSubview(self)
            NSLayoutConstraint.activate([
                topAnchor.constraint(equalTo: hostView.safeAreaLayoutGuide.topAnchor, constant: 8),
                trailingAnchor.constraint(equalTo: hostView.safeAreaLayoutGuide.trailingAnchor, constant: -12)
            ])
        }
        hostView.bringSubviewToFront(self)
    }
}
