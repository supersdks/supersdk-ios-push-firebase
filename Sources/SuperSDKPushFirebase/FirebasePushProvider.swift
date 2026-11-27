//
//  FirebasePushProvider.swift
//  SuperSDKPushFirebase
//
//  SuperPush 的 Firebase 通道（SDK-F043 · WS-18-S3）。只负责 token：配置 Firebase、注册 APNs、
//  取 FCM token 并在刷新时交给 SDK。通知展示、点击回执与打开由 SuperSDK 核心统一处理。
//  本包只用 SuperSDK 的公开接口（宿主拿到的 SuperSDK 是二进制包）。
//
//  接入：
//      func getPushService() -> PushService? { pushService }
//      private let pushService = SDKPushService(provider: FirebasePushProvider())
//

import Foundation
import UIKit
import SuperSDK
import FirebaseCore
import FirebaseMessaging

public final class FirebasePushProvider: NSObject, PushProvider, MessagingDelegate {

    static let TAG = "SuperPush"

    public let providerName = "firebase"

    private weak var host: PushProviderHost?
    private let managesMessagingDelegate: Bool

    /// 最近一个 attach 过的实例：给宿主自有 MessagingDelegate 的转发口用。
    private static weak var current: FirebasePushProvider?

    /// - Parameter managesMessagingDelegate: true（默认）= 由本包设置 `Messaging.messaging().delegate`；
    ///   宿主自己已有 MessagingDelegate 时传 false，并在其中调用 `FirebasePushProvider.handleNewToken(_:)`。
    public init(managesMessagingDelegate: Bool = true) {
        self.managesMessagingDelegate = managesMessagingDelegate
        super.init()
    }

    // MARK: - PushProvider

    public func attach(host: PushProviderHost) {
        self.host = host
        FirebasePushProvider.current = self
        guard FirebasePushProvider.ensureFirebaseConfigured() else {
            host.onTokenUnavailable("Firebase is not configured: add GoogleService-Info.plist to the app target")
            return
        }
        if managesMessagingDelegate {
            Messaging.messaging().delegate = self
        }
        // 取 APNs token 不需要通知权限；Firebase 默认的 AppDelegate 代理会把它交给 Messaging。
        // 宿主关闭了代理（FirebaseAppDelegateProxyEnabled = NO）时，需要在
        // didRegisterForRemoteNotificationsWithDeviceToken 里调用 `FirebasePushProvider.setAPNSToken(_:)`。
        DispatchQueue.main.async {
            UIApplication.shared.registerForRemoteNotifications()
        }
    }

    public func fetchToken(completion: @escaping (String?) -> Void) {
        guard FirebaseApp.app() != nil else {
            completion(nil)
            return
        }
        Messaging.messaging().token { token, error in
            if let error = error {
                // 常见于 APNs token 还没到：之后 Firebase 会经 didReceiveRegistrationToken 补上。
                SLogger.w(FirebasePushProvider.TAG, "FCM token not available yet: \(error.localizedDescription)")
            }
            completion((token?.isEmpty ?? true) ? nil : token)
        }
    }

    // MARK: - MessagingDelegate

    public func messaging(_ messaging: Messaging, didReceiveRegistrationToken fcmToken: String?) {
        forward(fcmToken)
    }

    private func forward(_ token: String?) {
        guard let token = token, !token.isEmpty else { return }
        guard let host = host else {
            SLogger.w(FirebasePushProvider.TAG, "FCM token received before SuperSDK attached the provider; ignored")
            return
        }
        host.onToken(token)
    }

    // MARK: - 宿主转发口

    /// 宿主自己实现了 `MessagingDelegate` 时，在 `messaging(_:didReceiveRegistrationToken:)` 里调用。
    public static func handleNewToken(_ fcmToken: String?) {
        current?.forward(fcmToken)
    }

    /// 宿主关闭了 Firebase 的 AppDelegate 代理时，在
    /// `application(_:didRegisterForRemoteNotificationsWithDeviceToken:)` 里调用。
    public static func setAPNSToken(_ deviceToken: Data) {
        guard FirebaseApp.app() != nil else {
            SLogger.w(TAG, "setAPNSToken ignored: Firebase is not configured")
            return
        }
        Messaging.messaging().apnsToken = deviceToken
    }

    // MARK: - 内部

    /// 宿主没自己调用 `FirebaseApp.configure()` 时由本包调用；缺 GoogleService-Info.plist 则不配置。
    static func ensureFirebaseConfigured() -> Bool {
        if FirebaseApp.app() != nil { return true }
        guard Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil else {
            SLogger.e(TAG, "GoogleService-Info.plist not found in the app bundle; push token unavailable")
            return false
        }
        FirebaseApp.configure()
        return FirebaseApp.app() != nil
    }
}
