import UIKit
import SwiftUI
import OpenObserveSessionReplay
import OtherSDKStandIn

// Reference types: this SDK's `dd` is disfavored, so the other SDK's wins and these compile.
// The value types (Array, Dictionary, Double, UUID, CGSize, CGPoint, CGFloat, CGRect) stay ambiguous.
public func otherSDKExtensionPoint0() -> OtherExtension<JSONEncoder> { JSONEncoder().dd } // JSONEncoder
public func otherSDKExtensionPoint1() -> OtherExtension<Thread> { Thread.current.dd } // Thread
public func otherSDKExtensionPoint2() -> OtherExtension<UIApplication> { UIApplication.shared.dd } // UIApplication
public func otherSDKExtensionPoint3() -> OtherExtension<URLSessionDataTask> { URLSession.shared.dataTask(with: URL(string: "https://e.com")!).dd } // URLSessionTask
public func otherSDKExtensionPoint4() -> OtherExtension<Bundle> { Bundle.main.dd } // Bundle
public func otherSDKExtensionPoint5() -> OtherExtension<UIImage> { UIImage().dd } // UIImage
public func otherSDKExtensionPoint6() -> OtherExtension<UIColor> { UIColor.red.dd } // UIColor
public func otherSDKExtensionPoint7() -> OtherExtension<SwiftUI.Path> { SwiftUI.Path().dd } // SwiftUI.Path
