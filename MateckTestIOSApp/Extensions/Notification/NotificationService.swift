//
//  NotificationService.swift
//  MateckTestIOSApp
//
//  Created by Định Nguyễn on 24/9/25.
//

import UIKit
import UserNotifications
import Intents

enum NotificationScreenShow {
    case home
    case chat
    case other
}

class NotificationServiceChat: NSObject {
    
    static let shared = NotificationServiceChat()
    var localNotification = LocalNotification()
    private override init() { super.init() }
    
    func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error = error {
                print("❌ Request authorization failed: \(error)")
                return
            }
            print(granted ? "✅ Notification permission granted" : "⚠️ Notification permission denied")
        }
    }
    
    
}
