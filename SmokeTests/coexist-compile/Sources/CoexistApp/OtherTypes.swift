import UIKit
import SwiftUI
import OpenObserveSessionReplay
import OtherSDKStandIn

// Unannotated on purpose: a return type would pick the other SDK's `dd` even if this SDK's were not disfavored.
// The value types (Array, Dictionary, Double, UUID, CGSize, CGPoint, CGFloat, CGRect) stay ambiguous and are not listed.
public func otherSDKExtensionPoints() {
    _ = JSONEncoder().dd
    _ = Thread.current.dd
    _ = UIApplication.shared.dd
    _ = URLSession.shared.dataTask(with: URL(string: "https://e.com")!).dd
    _ = Bundle.main.dd
    _ = UIImage().dd
    _ = UIColor.red.dd
    _ = SwiftUI.Path().dd
}
