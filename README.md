# SuperSDK Push · Firebase (iOS Swift Package)

Firebase channel for SuperPush, the push notification module of SuperSDK. Published automatically by
the SuperSDK release pipeline together with [supersdk-ios](https://github.com/supersdks/supersdk-ios);
every version is a tag, and version `X` of this package depends on SuperSDK `X` exactly. Do not edit
this repository by hand (source: `packages/ios-sdk-push-firebase` in the SuperSDK monorepo).

Latest published here: `3.0.52-SNAPSHOT`

## Add the package

```swift
dependencies: [
    .package(url: "https://github.com/supersdks/supersdk-ios-push-firebase.git", exact: "3.0.52-SNAPSHOT")
],
targets: [
    .target(name: "YourApp", dependencies: [
        .product(name: "SuperSDKPushFirebase", package: "supersdk-ios-push-firebase")
    ])
]
```

This brings in SuperSDK (same version) and FirebaseMessaging (firebase-ios-sdk 11–13). Requires iOS 16+.
Test builds are `x.y.z-SNAPSHOT`; pin them with `exact:`.

## Wire it up

1. Add `GoogleService-Info.plist` to the app target, enable the **Push Notifications** capability, and
   upload your APNs authentication key in the Firebase console (Project settings → Cloud Messaging).
2. Return the push service from your `SuperSDKProvider`:

```swift
import SuperSDK
import SuperSDKPushFirebase

final class MyProvider: SuperSDKProvider {
    private let pushService = SDKPushService(provider: FirebasePushProvider())
    func getPushService() -> PushService? { pushService }
}
```

3. Ask for permission at a suitable moment:
   `SuperSDKManager.shared.getPushService()?.requestPermission { result in … }`.

The device then registers itself with the SuperPlatform console. If your app does not call
`FirebaseApp.configure()` itself, the provider does it; if it does, call it before
`SuperSDKManager.shared.initialize`, and initialize SuperSDK synchronously in
`application(_:didFinishLaunchingWithOptions:)`. Full guide (foreground display, taps,
`verified`, forwarding when you already own the notification or messaging delegate):
https://www.superplatform.ai/superpush/
