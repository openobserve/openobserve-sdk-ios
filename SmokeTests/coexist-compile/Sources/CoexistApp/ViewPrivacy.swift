import UIKit
import OpenObserveSessionReplay
import OtherSDKStandIn

/// `view.dd` is the other SDK's alone, so its members are reachable without ambiguity.
public func configurePrivacy(of view: UIView) {
    view.o2.sessionReplayPrivacyOverrides.hide = true
    _ = view.dd.sessionReplayPrivacyOverrides
}
