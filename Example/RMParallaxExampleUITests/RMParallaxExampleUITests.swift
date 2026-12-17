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

import XCTest

/// Uses the example app as a person would, through its accessibility elements: pages through the introduction, rotates
/// it, and closes it.
final class RMParallaxExampleUITests: XCTestCase {
    private let texts = ["SHARE LIGHTBOXES WITH YOUR TEAM", "FOLLOW WORLD CLASS PHOTOGRAPHERS", "EXPLORE OUR COLLECTION BY CATEGORY"]

    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testPagingThroughAndClosingTheIntroduction() {
        let app = XCUIApplication()
        app.launch()
        let pages = app.scrollViews.firstMatch
        XCTAssertTrue(pages.waitForExistence(timeout: 30), "The introduction did not appear.")
        expectOnlyPage(0, in: app)
        expectLaidOutForWindow(0, in: app)

        turnPage(of: pages, forward: true)
        expectOnlyPage(1, in: app)
        turnPage(of: pages, forward: true)
        expectOnlyPage(2, in: app)
        turnPage(of: pages, forward: false)
        expectOnlyPage(1, in: app)

        app.buttons["Close"].tap()
        XCTAssertTrue(pages.waitForNonExistence(timeout: 10), "The introduction was not removed.")
        XCTAssertTrue(app.staticTexts["Hello..."].isHittable)
    }

    /// The example supports rotation on iPad only, where the library's layout was once fixed at its first size.
    @MainActor
    func testRotationKeepsThePageShowing() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "The example rotates on iPad only.")
        let device = XCUIDevice.shared
        device.orientation = .portrait
        addTeardownBlock { @MainActor in XCUIDevice.shared.orientation = .portrait }
        let app = XCUIApplication()
        app.launch()
        let pages = app.scrollViews.firstMatch
        XCTAssertTrue(pages.waitForExistence(timeout: 30), "The introduction did not appear.")
        expectOnlyPage(0, in: app)
        turnPage(of: pages, forward: true)
        expectOnlyPage(1, in: app)

        device.orientation = .landscapeLeft
        expectOnlyPage(1, in: app)
        expectLaidOutForWindow(1, in: app)
        device.orientation = .portrait
        expectOnlyPage(1, in: app)
        expectLaidOutForWindow(1, in: app)
    }

    /// Drags the pages across most of their width and holds before lifting, so paging moves on by exactly one page
    /// whatever the release speed. XCUIElement.swipeLeft() covers about 200 points, under half an iPad page, so whether
    /// it turned the page depended on how fast UIKit judged the release to be.
    @MainActor
    private func turnPage(of pages: XCUIElement, forward: Bool) {
        let start = pages.coordinate(withNormalizedOffset: CGVector(dx: forward ? 0.9 : 0.1, dy: 0.5))
        let end = pages.coordinate(withNormalizedOffset: CGVector(dx: forward ? 0.1 : 0.9, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .default, thenHoldForDuration: 0.1)
    }

    /// Checks that the page is laid out for the window's current size: the library puts a page's text at the page's
    /// vertical middle, which after a rotation is the window's middle only if the pages were laid out again.
    @MainActor
    private func expectLaidOutForWindow(_ index: Int, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let text = app.staticTexts[texts[index]].frame
        let window = app.windows.firstMatch.frame
        XCTAssertEqual(text.minY, window.midY, accuracy: 1.0, "Page \(index + 1) is not laid out for the window (text at \(text), window \(window)).", file: file, line: line)
    }

    /// Waits, within a bound, until the page's text is on screen and the other pages' are not.
    @MainActor
    private func expectOnlyPage(_ index: Int, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let expectations = texts.indices.map { page in
            XCTNSPredicateExpectation(predicate: NSPredicate(format: "isHittable == %@", NSNumber(value: page == index)), object: app.staticTexts[texts[page]])
        }
        let result = XCTWaiter().wait(for: expectations, timeout: 10)
        XCTAssertEqual(result, .completed, "Page \(index + 1) is not the only page showing.", file: file, line: line)
    }
}
