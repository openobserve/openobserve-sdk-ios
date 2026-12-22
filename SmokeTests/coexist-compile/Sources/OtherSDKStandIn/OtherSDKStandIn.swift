import UIKit
import SwiftUI

/// Stands in for a second SDK in the same app that publishes its own `dd` extension point
/// on the same Foundation and UIKit types, the way the upstream SDK does.
public struct OtherExtension<ExtendedType> {
    public let type: ExtendedType

    public init(_ type: ExtendedType) {
        self.type = type
    }
}

public struct OtherOverrides {}

public protocol OtherExtended {
    associatedtype ExtendedType

    var dd: OtherExtension<ExtendedType> { get set }
}

extension OtherExtended {
    public var dd: OtherExtension<Self> {
        get { OtherExtension(self) }
        set {}
    }
}

extension UIView: OtherExtended {}

extension OtherExtension where ExtendedType: UIView {
    public var sessionReplayPrivacyOverrides: OtherOverrides { OtherOverrides() }
}

extension JSONEncoder: OtherExtended {}
extension Thread: OtherExtended {}
extension Array: OtherExtended {}
extension Dictionary: OtherExtended {}
extension UIApplication: OtherExtended {}
extension URLSessionTask: OtherExtended {}
extension Double: OtherExtended {}
extension UUID: OtherExtended {}
extension Bundle: OtherExtended {}
extension UIImage: OtherExtended {}
extension CGSize: OtherExtended {}
extension CGPoint: OtherExtended {}
extension CGFloat: OtherExtended {}
extension CGRect: OtherExtended {}
extension UIColor: OtherExtended {}
extension SwiftUI.Path: OtherExtended {}
