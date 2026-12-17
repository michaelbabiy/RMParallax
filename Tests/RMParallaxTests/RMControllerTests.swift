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

import Testing
import UIKit
@testable import RMParallax

@MainActor
final class RMControllerTests {
    private let portrait = CGSize(width: 375.0, height: 667.0)
    private let landscape = CGSize(width: 667.0, height: 375.0)
    private var window: UIWindow?

    /// A controller whose view a parent has added and sized, laid out as UIKit does before the view appears.
    private func makeController(itemCount: Int = 3, style: RMController.Style = .subtle, size: CGSize) -> RMController {
        let items = (1...itemCount).map { RMItem(image: UIImage(systemName: "photo")!, text: "Item \($0)") }
        let controller = RMController(with: items, style: style)
        controller.view.frame = CGRect(origin: .zero, size: size)
        controller.view.layoutIfNeeded()
        return controller
    }

    /// A controller shown in a window, the only place where views have safe-area insets.
    private func makeController(size: CGSize, safeAreaInsets: UIEdgeInsets) -> RMController {
        let controller = RMController(with: (1...3).map { RMItem(image: UIImage(systemName: "photo")!, text: "Item \($0)") })
        let window = UIWindow(frame: CGRect(origin: .zero, size: size))
        window.rootViewController = controller
        window.isHidden = false
        controller.additionalSafeAreaInsets = safeAreaInsets
        window.layoutIfNeeded()
        self.window = window
        return controller
    }

    /// Sends a button's touch-up-inside actions to their targets, as UIKit does for a tap. UIControl.sendActions(for:)
    /// can't be used: it delivers through the application object, and package tests run without one.
    private func tap(_ button: UIButton) {
        for target in button.allTargets {
            for action in button.actions(forTarget: target, forControlEvent: .touchUpInside) ?? [] {
                _ = (target.base as? NSObject)?.perform(NSSelectorFromString(action), with: button)
            }
        }
    }

    /// Whether two scroll positions are the same to within half a point: a scroll view rounds its offset to whole pixels.
    private func isClose(_ offset: CGPoint, to expected: CGPoint) -> Bool {
        abs(offset.x - expected.x) <= 0.5 && abs(offset.y - expected.y) <= 0.5
    }

    @Test func pagesAreLaidOutSideBySide() {
        let controller = makeController(size: portrait)

        #expect(controller.pages.count == 3)
        #expect(controller.scrollView.contentSize == CGSize(width: 3.0 * 375.0, height: 667.0))
        for (index, page) in controller.pages.enumerated() {
            #expect(page.container.frame == CGRect(x: 375.0 * CGFloat(index), y: 0.0, width: 375.0, height: 667.0))
            #expect(page.imageView.frame.size == portrait)
            #expect(page.label.text == "Item \(index + 1)")
            #expect(page.label.frame.origin == CGPoint(x: 10.0, y: 333.5))
            #expect(page.label.frame.width == 300.0)
        }
    }

    /// Each page's image and text sit at a fixed fraction of the page's distance from its resting place (0.4 and 0.8),
    /// whatever sequence of scroll positions led there: forwards, backwards, and jumps across several pages without the
    /// deceleration that a slow swipe ends with. Twelve pages, because the pages were once found by view tags, which
    /// collide from the tenth page on.
    @Test func parallaxFollowsTheScrollPosition() {
        for style in [RMController.Style.subtle, .motion] {
            let controller = makeController(itemCount: 12, style: style, size: portrait)
            for position in [0.5, 1.0, 0.25, 3.0, 9.0, 9.625, 11.0, 2.375, 0.0] {
                controller.scrollView.contentOffset.x = position * portrait.width
                for (index, page) in controller.pages.enumerated() {
                    let distance = (position - Double(index)) * portrait.width
                    #expect(isClose(page.imageScrollView.contentOffset, to: CGPoint(x: -0.4 * distance, y: 0.0)), "image of page \(index + 1) at position \(position), \(style): \(page.imageScrollView.contentOffset)")
                    #expect(isClose(page.textScrollView.contentOffset, to: CGPoint(x: -0.8 * distance, y: 0.0)), "text of page \(index + 1) at position \(position), \(style): \(page.textScrollView.contentOffset)")
                }
            }
        }
    }

    /// A rotation or a resized window lays the pages out again for the new size and keeps the page that was showing.
    @Test func sizeChangeKeepsThePageShowing() {
        let controller = makeController(size: portrait)
        controller.scrollView.contentOffset.x = portrait.width

        controller.view.frame.size = landscape
        controller.view.layoutIfNeeded()

        #expect(controller.scrollView.contentSize == CGSize(width: 3.0 * 667.0, height: 375.0))
        #expect(controller.scrollView.contentOffset == CGPoint(x: 667.0, y: 0.0))
        for (index, page) in controller.pages.enumerated() {
            #expect(page.container.frame == CGRect(x: 667.0 * CGFloat(index), y: 0.0, width: 667.0, height: 375.0))
            #expect(page.imageView.frame.size == landscape)
            #expect(page.label.frame.origin == CGPoint(x: 10.0, y: 187.5))
        }
        #expect(controller.pages[1].imageScrollView.contentOffset == .zero)
        #expect(controller.pages[1].textScrollView.contentOffset == .zero)
    }

    /// Safe-area insets, such as those of an iPhone in landscape, neither shift nor inset the pages.
    @Test func pagesIgnoreSafeAreaInsets() {
        let controller = makeController(size: landscape, safeAreaInsets: UIEdgeInsets(top: 0.0, left: 59.0, bottom: 21.0, right: 59.0))

        #expect(controller.view.safeAreaInsets.left == 59.0)
        #expect(controller.scrollView.adjustedContentInset == .zero)
        #expect(controller.scrollView.contentOffset == .zero)
        for page in controller.pages {
            #expect(page.imageScrollView.adjustedContentInset == .zero)
            #expect(page.textScrollView.adjustedContentInset == .zero)
        }
    }

    /// The close button needs no image from the app (the package brings its own), is labelled for VoiceOver, is large
    /// enough to tap, and sits above the bottom of the safe area, clear of the Home indicator.
    @Test func closeButton() {
        let controller = makeController(size: portrait, safeAreaInsets: UIEdgeInsets(top: 0.0, left: 0.0, bottom: 34.0, right: 0.0))

        #expect(controller.dismissButton.image(for: .normal) != nil)
        #expect(controller.dismissButton.accessibilityLabel == "Close")
        #expect(controller.dismissButton.frame.size == CGSize(width: 44.0, height: 44.0))
        #expect(isClose(controller.dismissButton.center, to: CGPoint(x: 187.5, y: 667.0 - 34.0 - 21.5)))
    }

    @Test func closeButtonCallsDismiss() {
        let controller = makeController(size: portrait)
        var calls = 0
        controller.dismiss = { calls += 1 }

        tap(controller.dismissButton)

        #expect(calls == 1)
    }

    /// The controller holds no reference cycle of its own: dismissed the way the README shows, it is released with its
    /// views and images.
    @Test func controllerIsReleasedAfterDismissal() {
        weak var released: RMController?
        autoreleasepool {
            let parent = UIViewController()
            let introducing = RMController(with: [RMItem(image: UIImage(systemName: "photo")!, text: "Item")])
            introducing.dismiss = { [weak introducing] in
                introducing?.willMove(toParent: nil)
                introducing?.view.removeFromSuperview()
                introducing?.removeFromParent()
            }
            parent.addChild(introducing)
            introducing.view.frame = parent.view.bounds
            parent.view.addSubview(introducing.view)
            introducing.didMove(toParent: parent)
            introducing.view.layoutIfNeeded()

            tap(introducing.dismissButton)

            #expect(parent.children.isEmpty)
            released = introducing
        }
        #expect(released == nil)
    }
}
