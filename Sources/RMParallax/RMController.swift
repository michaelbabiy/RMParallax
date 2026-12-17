// RMParallax
//
// Copyright (c) 2016 RMParallax
//
// Created by Raphael Miller & Michael Babiy
//
// Permission is hereby granted, free of charge, to any person obtaining a copy
// of this software and associated documentation files (the "Software"), to deal
// in the Software without restriction, including without limitation the rights
// to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is
// furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in
// all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
// IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
// AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
// LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
// OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
// THE SOFTWARE.

import UIKit

/// Pages through items, each an image filling the page with text over it, with a parallax effect: while a page moves,
/// its image and its text move at their own, slower rates.
///
/// Add it as a child view controller, and remove it in ``dismiss``, which runs when the person taps the close button.
open class RMController : UIViewController {
    /// Runs when the person taps the close button. The controller keeps this closure, so capture the controller weakly
    /// in it.
    public var dismiss: DismissCompletion?

    let scrollView = UIScrollView()
    let dismissButton = UIButton(type: .custom)
    private(set) var pages: [Page] = []

    private let items: [RMItem]
    private let style: Style
    private var laidOutSize = CGSize.zero

    /// How the pages move.
    public enum Style {
        /// The images also move a little as the device tilts.
        case motion
        /// The images move only with the paging.
        case subtle
    }

    /// The views of one item. Its image and its text each sit in a scroll view of their own, which is moved relative to
    /// the page to create the parallax effect.
    struct Page {
        let container: UIView
        let imageScrollView: UIScrollView
        let imageView: UIImageView
        let textScrollView: UIScrollView
        let label: UILabel
    }

    /// Creates a controller that pages through the items.
    ///
    /// - Parameters:
    ///   - items: The items to page through, in order.
    ///   - style: The style to apply when paging.
    public required init(with items: [RMItem], style: Style = .subtle) {
        self.items = items
        self.style = style
        super.init(nibName: nil, bundle: nil)
    }

    public required init?(coder aDecoder: NSCoder) {
        fatalError("Use init(with:style:).")
    }

    // MARK: Life Cycle

    open override func viewDidLoad() {
        super.viewDidLoad()
        setupScrollView()
        setupDismissButton()
        setupItems()
    }

    open override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        layoutPages()
    }

    // MARK: Setup

    private func setupScrollView() {
        view.addSubview(scrollView)
        scrollView.delegate = self
        scrollView.bounces = false
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.isPagingEnabled = true
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor).isActive = true
        scrollView.topAnchor.constraint(equalTo: view.topAnchor).isActive = true
        scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor).isActive = true
        scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor).isActive = true
    }

    private func setupDismissButton() {
        view.insertSubview(dismissButton, aboveSubview: scrollView)
        dismissButton.setImage(Self.dismissButtonImage, for: .normal)
        dismissButton.accessibilityLabel = "Close"
        dismissButton.addTarget(self, action: #selector(closeButtonSelected(_:)), for: .touchUpInside)
        dismissButton.translatesAutoresizingMaskIntoConstraints = false
        // A 44-point touch target, centred where the 23-point button 10 points above the bottom edge used to be, now
        // measured from the safe area so that the button stays clear of the Home indicator.
        dismissButton.widthAnchor.constraint(equalToConstant: 44.0).isActive = true
        dismissButton.heightAnchor.constraint(equalToConstant: 44.0).isActive = true
        dismissButton.centerXAnchor.constraint(equalTo: view.centerXAnchor).isActive = true
        dismissButton.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -(10.0 + 23.0 / 2.0)).isActive = true
    }

    private func setupItems() {
        pages = items.map { item in
            let page = makePage(with: item)
            scrollView.addSubview(page.container)
            addMotionEffect(to: page.imageView)
            return page
        }
    }

    // MARK: Layout

    /// Lays the pages out whenever the size changes, such as on rotation or when a window is resized, and keeps the page
    /// that was showing.
    private func layoutPages() {
        let size = scrollView.bounds.size
        guard size != laidOutSize else { return }
        let pageShowing = currentPage
        laidOutSize = size

        for (index, page) in pages.enumerated() {
            let pageFrame = CGRect(origin: .zero, size: size)
            page.container.frame = pageFrame.offsetBy(dx: size.width * CGFloat(index), dy: 0.0)
            page.imageScrollView.frame = pageFrame
            page.textScrollView.frame = pageFrame
            page.imageView.frame = CGRect(x: 0.0, y: 0.0, width: size.width + style.motionFrameOffset, height: size.height + style.motionFrameOffset)

            let textWidth = min(style.textSpan, max(size.width - 20.0, 0.0))
            let textRect = items[index].text.boundingRect(with: CGSize(width: textWidth, height: .greatestFiniteMagnitude), options: .usesLineFragmentOrigin, attributes: [.font: style.font], context: nil)
            page.label.frame = CGRect(x: 10.0, y: size.height / 2.0, width: textWidth, height: textRect.height)
        }
        scrollView.contentSize = CGSize(width: size.width * CGFloat(pages.count), height: size.height)
        scrollView.contentOffset = CGPoint(x: size.width * CGFloat(pageShowing), y: 0.0)
        updateParallax()
    }

    /// The page nearest the scroll position, measured with the size the pages were last laid out for.
    private var currentPage: Int {
        guard laidOutSize.width > 0.0, !pages.isEmpty else { return 0 }
        let page = Int((scrollView.contentOffset.x / laidOutSize.width).rounded())
        return min(max(page, 0), pages.count - 1)
    }

    /// Moves each page's image and text by a fraction of the page's distance from its resting place, which creates the
    /// parallax effect. The positions follow from the scroll position alone, so no swipe, however fast, and no change of
    /// size can leave a page out of place.
    private func updateParallax() {
        let width = scrollView.bounds.width
        guard width > 0.0 else { return }
        for (index, page) in pages.enumerated() {
            let distance = scrollView.contentOffset.x - width * CGFloat(index)
            page.imageScrollView.contentOffset = CGPoint(x: -style.viewOffsetMultiplier * distance, y: 0.0)
            page.textScrollView.contentOffset = CGPoint(x: -style.textOffsetMultiplier * distance, y: 0.0)
        }
    }

    // MARK: Factory

    private func makePage(with item: RMItem) -> Page {
        let page = Page(container: UIView(), imageScrollView: makeScrollView(), imageView: makeImageView(with: item.image), textScrollView: makeScrollView(), label: makeLabel(with: item.text))
        page.textScrollView.addSubview(page.label)
        page.imageScrollView.addSubview(page.imageView)
        page.imageScrollView.addSubview(page.textScrollView)
        page.container.addSubview(page.imageScrollView)
        return page
    }

    private func makeImageView(with image: UIImage) -> UIImageView {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFill
        imageView.image = image
        return imageView
    }

    private func makeLabel(with text: String) -> UILabel {
        let label = UILabel()
        label.numberOfLines = 0
        label.text = text
        label.textColor = style.textColor
        label.font = style.font
        return label
    }

    private func makeScrollView() -> UIScrollView {
        let internalScrollView = UIScrollView()
        internalScrollView.isScrollEnabled = false
        internalScrollView.contentInsetAdjustmentBehavior = .never
        return internalScrollView
    }

    /// The close button's image: the app's own image named "close_button" if it has one, as earlier versions required,
    /// otherwise the one RMParallax provides.
    private static var dismissButtonImage: UIImage? {
        UIImage(named: "close_button") ?? UIImage(named: "close_button", in: resourceBundle, compatibleWith: nil)
    }

    private static var resourceBundle: Bundle {
        #if SWIFT_PACKAGE
        return .module
        #else
        return Bundle(for: RMController.self)
        #endif
    }

    // MARK: Motion

    private func addMotionEffect(to view: UIView) -> Void {
        let xMotion = UIInterpolatingMotionEffect(keyPath: "center.x", type: .tiltAlongHorizontalAxis)
        let yMotion = UIInterpolatingMotionEffect(keyPath: "center.y", type: .tiltAlongVerticalAxis)
        xMotion.minimumRelativeValue = (-style.motionMagnitude)
        xMotion.maximumRelativeValue = (style.motionMagnitude)
        yMotion.minimumRelativeValue = (-style.motionMagnitude)
        yMotion.maximumRelativeValue = (style.motionMagnitude)
        let motionGroup = UIMotionEffectGroup()
        motionGroup.motionEffects = [xMotion, yMotion]
        view.addMotionEffect(motionGroup)
    }

    // MARK: Action

    @objc private func closeButtonSelected(_ sender: UIButton) {
        dismiss?()
    }

    public typealias DismissCompletion = () -> Void
}

extension RMController: UIScrollViewDelegate {
    public func scrollViewDidScroll(_ scrollView: UIScrollView) {
        updateParallax()
    }
}
