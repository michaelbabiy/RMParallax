RMParallax is a simple iOS library for introducing the features of your app on first launch. See it in [action](https://www.youtube.com/watch?v=5QRMohq1nBE).

## Requirements

- iOS 15.0+
- Xcode 16.0+
- Swift 6.0+

## Installation

### Swift Package Manager

In Xcode, go to File → Add Package Dependencies and enter the repository URL. Select the `main` branch and add RMParallax to your app target.

Alternatively, add the following dependency to your `Package.swift`:

```swift
.package(url: "https://github.com/michaelbabiy/RMParallax.git", branch: "main")
```

### Manually

- [x] Add the **Sources/RMParallax** folder to your project.
- [x] There is no step two.

## Usage

Getting started with RMParallax is simple. First, create your items:

```swift
import RMParallax

let item1 = RMItem(image: UIImage(named: "item1")!, text: "SHARE LIGHTBOXES WITH YOUR TEAM")
let item2 = RMItem(image: UIImage(named: "item2")!, text: "FOLLOW WORLD CLASS PHOTOGRAPHERS")
let item3 = RMItem(image: UIImage(named: "item3")!, text: "EXPLORE OUR COLLECTION BY CATEGORY")
let items = [item1, item2, item3]
```

Create an instance of `RMController` with the items you just created:

```swift
let introducing = RMController(with: items)
introducing.dismiss = { [weak introducing] in
    introducing?.willMove(toParent: nil)
    introducing?.view.removeFromSuperview()
    introducing?.removeFromParent()
}
```

Add it to your view controller:

```swift
addChild(introducing)
introducing.view.frame = view.bounds
introducing.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
view.addSubview(introducing.view)
introducing.didMove(toParent: self)
```

RMParallax uses a closure to notify you when the user is done paging through the introduction. Make sure to capture the controller weakly to avoid a retain cycle.

For an additional motion effect, initialize the controller with the `.motion` style:

```swift
let introducing = RMController(with: items, style: .motion)
```

RMParallax supports device rotation and window resizing. You can also customize the close button by adding an image named `close_button` to your app's asset catalog.

Check out the included sample project to see how it all works. Open `Example/RMParallaxExample.xcodeproj` and run the `RMParallaxExample` scheme.

## Tests

To run the library and sample project's UI tests, execute the following commands from the repository root:

```bash
xcodebuild test -scheme RMParallax -destination 'platform=iOS Simulator,name=iPhone 17'
xcodebuild test -project Example/RMParallaxExample.xcodeproj -scheme RMParallaxExample -destination 'platform=iOS Simulator,name=iPhone 17'
```

## Creators

- [Michael Babiy](http://twitter.com/michael.babiy)
- Raphael Miller

## License

RMParallax is available under the MIT license. See [LICENSE](LICENSE).
