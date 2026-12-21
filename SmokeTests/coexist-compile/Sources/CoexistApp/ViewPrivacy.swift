import UIKit
import OpenObserveSessionReplay
import OtherSDKStandIn

/// Compiles only when `UIView` has no `dd` extension point of this SDK next to the other SDK's.
public func configurePrivacy(of view: UIView) {
    view.o2.sessionReplayPrivacyOverrides.hide = true
    _ = view.dd.sessionReplayPrivacyOverrides
}
