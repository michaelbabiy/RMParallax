# RMParallax

[![Swift 6](https://img.shields.io/badge/Swift-6-orange.svg?style=flat)](https://developer.apple.com/swift/)
[![Platforms](https://img.shields.io/badge/Platforms-iOS-lightgray.svg?style=flat)](https://developer.apple.com/swift/)
[![Twitter](https://img.shields.io/badge/Twitter-@michaelbabiy-blue.svg?style=flat)](http://twitter.com/michaelbabiy)

RMParallax is a library designed to help you introduce the features of your app on the first app launch. See it in [action](https://www.youtube.com/watch?v=5QRMohq1nBE).

## Requirements

- iOS 15.0+
- Xcode 16.0+
- Swift 6.0+

## Installation

### Swift Package Manager

In Xcode, choose File > Add Package Dependencies, enter `https://github.com/michaelbabiy/RMParallax.git`, and add the **RMParallax** library to your app target. RMParallax has no tagged releases, so choose the `master` branch as the dependency rule. In a `Package.swift`:

```swift
.package(url: "https://github.com/michaelbabiy/RMParallax.git", branch: "master")
```

### Manually

- [X] Add the **Sources/RMParallax** folder containing ```RMController.swift```, ```RMItem.swift```, ```RMStyle.swift``` and ```Resources/Images.xcassets``` to your project
- [X] There is no step two

## Usage

RMParallax is simple to use. All you have to do is create RMItem:

```swift
import RMParallax

let item1 = RMItem(image: UIImage(named: "item1")!, text: "SHARE LIGHTBOXES WITH YOUR TEAM")
let item2 = RMItem(image: UIImage(named: "item2")!, text: "FOLLOW WORLD CLASS PHOTOGRAPHERS")
let item3 = RMItem(image: UIImage(named: "item3")!, text: "EXPLORE OUR COLLECTION BY CATEGORY")
let items = [item1, item2, item3]
```

Create RMParallax controller with items you created earlier:

```swift
let introducing = RMController(with: items)
introducing.dismiss = { [weak introducing] in
    introducing?.willMove(toParent: nil)
    introducing?.view.removeFromSuperview()
    introducing?.removeFromParent()
}
```

Add your RMParallax controller to the view controller:

```swift
addChild(introducing)
introducing.view.frame = view.bounds
introducing.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
view.addSubview(introducing.view)
introducing.didMove(toParent: self)
```

> RMParallax uses closures to notify presenting view controller when the user is done paging through. The controller keeps the closure, so capture the controller weakly in it, as above: a strong reference would keep the controller and its images in memory after it is removed.

`RMController(with: items, style: .motion)` also moves the images a little as the device tilts. The pages follow rotation and window resizing. The close button uses RMParallax's own image, or your app's if its asset catalog has an image named `close_button`.

Please checkout included sample project: open `Example/RMParallaxExample.xcodeproj` and run the **RMParallaxExample** scheme.

## Tests

From the repository's folder, run the library's tests, then the sample project's UI tests:

```bash
xcodebuild test -scheme RMParallax -destination 'platform=iOS Simulator,name=iPhone 17'
xcodebuild test -project Example/RMParallaxExample.xcodeproj -scheme RMParallaxExample -destination 'platform=iOS Simulator,name=iPhone 17'
```

## Creators
* [Michael Babiy](http://twitter.com/michael.babiy)
* Raphael Miller

## License

RMParallax is available under the MIT license. See [LICENSE](LICENSE).
