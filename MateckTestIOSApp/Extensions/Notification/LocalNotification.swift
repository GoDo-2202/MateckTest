//
//  LocalNotification.swift
//  MateckTestIOSApp
//
//  Created by Định Nguyễn on 24/9/25.
//

import UserNotifications
import Foundation
import Intents

class LocalNotification {
    // MARK: - State & Configuration
    private var lastNotificationTime: TimeInterval = 0 // ⏱ Dùng để nhớ thời điểm gửi thông báo gần nhất (hiện tại chưa thấy sử dụng)
    private var notificationCountInCurrentSecond = 0   // Đếm số thông báo đã gửi trong 1 giây
    private var currentSecondTimestamp: TimeInterval = 0 // Giữ timestamp của giây hiện tại (floor -> làm tròn xuống)
    
    private let notificationQueue = NotificationQueue() // 📨 Hàng đợi (actor) chứa các request chưa gửi
    private let maxNotificationsPerSecond = 10          // Giới hạn số thông báo gửi tối đa mỗi giây
    private let throttleDelay: TimeInterval = 0.05      // Delay nhỏ giữa các batch để giảm spam
    private let maxBatchSize = 10                       // Số lượng tối đa mỗi batch gửi ra
    
    static let notiLocal = "NOTI_LOCAL" // 🔑 Identifier cho loại notification
    
    init() {}
    
    // MARK: - Public API
    func triggerLocalNotification(from message: UserModel) {
        // Tạo content cho notification từ UserModel
        let content = UNMutableNotificationContent()
        content.title = message.name ?? "Unknown"
        content.body = message.description ?? "Unknown"
        content.sound = UNNotificationSound.default // 🔊 Mặc định có âm thanh
        content.threadIdentifier = "chat_detail"
//        if #available(iOS 15.0, *) {
//            content.interruptionLevel = .timeSensitive
//            content.relevanceScore = 1.0 // Ưu tiên hiển thị thay vì gộp summary
//        }
        let identifier = UUID().uuidString // 🔑 ID unique để phân biệt request
        sendLocalNotification(content: content, identifier: identifier, senderName: "Godo")
    }
    
    // Gửi local notification (chuẩn bị thêm metadata người gửi)
    private func sendLocalNotification(
        content: UNMutableNotificationContent,
        identifier: String,
        senderName: String?
    ) {
        var personNameComponents = PersonNameComponents()
        personNameComponents.nickname = senderName // 🧑 Đặt nickname (tên hiển thị người gửi)
        
        // Setup notification content có kèm thông tin người gửi (SiriKit Intent)
        self.setupNotificationContent(
            imageData: Data(),
            isShowAvatar: false,
            content: content,
            personNameComponents: personNameComponents,
            identifier: identifier
        )
    }
    
    // MARK: - Setup Notification Content
    private func setupNotificationContent(
        imageData: Data,
        isShowAvatar: Bool,
        content: UNMutableNotificationContent,
        personNameComponents: PersonNameComponents,
        identifier: String
    ) {
        // 1. Tạo ảnh đại diện (nếu có)
        let avatar = INImage(imageData: imageData)
        
        // 2. Tạo INPerson (thông tin người gửi)
        let senderPerson = INPerson(
            personHandle: INPersonHandle(value: "", type: .unknown), // Không có số điện thoại/email
            nameComponents: personNameComponents,
            displayName: personNameComponents.nickname,
            image: isShowAvatar ? avatar : nil, // Chỉ set nếu cho phép hiển thị avatar
            contactIdentifier: nil,
            customIdentifier: nil,
            isMe: false, // Người gửi không phải là chính mình
            suggestionType: .none
        )
        
        // 3. Tạo INSendMessageIntent (intent gửi tin nhắn)
        let intent = INSendMessageIntent(
            recipients: nil,
            outgoingMessageType: .outgoingMessageText,
            content: nil,
            speakableGroupName: INSpeakableString(spokenPhrase: personNameComponents.nickname ?? ""),
            conversationIdentifier: "Identifier",
            serviceName: nil,
            sender: senderPerson,
            attachments: nil
        )
        
        // 4. Tạo INInteraction để donate cho Siri (giúp hiển thị UI rich notification giống iMessage)
        let interaction = INInteraction(intent: intent, response: nil)
        interaction.direction = .incoming
        // 5. Gọi donate + trigger notification (async)
        Task {
            await donateAndTrigger(interaction: interaction, content: content, identifier: identifier)
        }
    }
    
    // MARK: - Donate & Trigger
    private func donateAndTrigger(
        interaction: INInteraction,
        content: UNMutableNotificationContent,
        identifier: String
    ) async {
        // 1. Donate cho Siri (để hệ thống "học" hành động này)
        do {
            try await interaction.donate()
        } catch {
            print("⚠️ Interaction donate error: \(error)")
        }
        
        // 2. Cập nhật content từ intent nếu có hỗ trợ UNNotificationContentProviding
        let finalContent: UNMutableNotificationContent
        if let provider = interaction.intent as? UNNotificationContentProviding,
           let updated = try? content.updating(from: provider) as? UNMutableNotificationContent {
            finalContent = updated // ✅ Có thông tin từ SiriKit
        } else {
            finalContent = content // 🔙 Fallback về content ban đầu
        }

        // 3. Tạo request và đẩy vào hàng đợi trigger
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: finalContent, trigger: trigger)
        triggerNotification(request: request)
    }
    
    // MARK: - Trigger Notification with Throttling
    func triggerNotification(request: UNNotificationRequest) {
        Task {
            let now = Date().timeIntervalSince1970
            let currentSecond = floor(now)
            
            // Reset bộ đếm nếu sang giây mới
            if currentSecond != currentSecondTimestamp {
                currentSecondTimestamp = currentSecond
                notificationCountInCurrentSecond = 0
                
                // Nếu queue còn thông báo tồn đọng → gửi ngay batch
                if await !notificationQueue.isEmpty {
                    await sendBatchNotifications()
                }
            }
            
            // Xóa bớt pending notification nếu quá nhiều (để tránh hệ thống reject)
            await cleanupPendingNotificationsIfNeeded()
            
            // Nếu hàng đợi đầy → xóa notification cũ nhất
            if await notificationQueue.count >= notificationQueue.maxQueueSize {
                await notificationQueue.removeFirst()
                print("⚠️ Queue full → removing oldest notification")
            }
            
            // Thêm request mới vào queue
            await notificationQueue.add(request)
            notificationCountInCurrentSecond += 1
            
            if notificationCountInCurrentSecond <= maxNotificationsPerSecond {
                // Delay nhẹ để gộp batch (tối ưu hiệu năng)
                try? await Task.sleep(nanoseconds: UInt64(throttleDelay * 1_000_000_000))
                await sendBatchNotifications()
            }
        }
    }
    
    // Xóa pending notification cũ nếu hệ thống đang giữ quá nhiều
    private func cleanupPendingNotificationsIfNeeded() async {
        let pending = await UNUserNotificationCenter.current().pendingNotificationRequests()
        if pending.count >= 60 {
            let numberToRemove = pending.count - 50
            let identifiersToRemove = pending.prefix(numberToRemove).map { $0.identifier }
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiersToRemove)
            print("🗑 Removed \(numberToRemove) pending notifications (keep <= 50)")
        }
    }
    
    // Gửi batch request từ queue
    func sendBatchNotifications() async {
        let batchRequests = await notificationQueue.nextBatch(maxBatchSize: maxBatchSize)
        for request in batchRequests {
            do {
                try await UNUserNotificationCenter.current().add(request)
            } catch {
                print("❌ Failed to add notification: \(error)")
            }
        }
    }
}

actor NotificationQueue {
    let maxQueueSize = 100 // Giới hạn queue
    private var pendingRequests: [UNNotificationRequest] = []

    func add(_ request: UNNotificationRequest) {
        // Nếu đầy → bỏ notification cũ
        if pendingRequests.count >= maxQueueSize {
            pendingRequests.removeFirst()
            print("⚠️ Queue full → removed oldest notification.")
        }
        pendingRequests.append(request)
    }

    func nextBatch(maxBatchSize: Int) -> [UNNotificationRequest] {
        // Lấy batch đầu tiên ra để gửi
        let batchSize = min(pendingRequests.count, maxBatchSize)
        let batch = Array(pendingRequests.prefix(batchSize))
        pendingRequests.removeFirst(batchSize)
        return batch
    }

    func removeFirst() {
        if !pendingRequests.isEmpty {
            pendingRequests.removeFirst()
        }
    }

    var isEmpty: Bool { pendingRequests.isEmpty }
    var count: Int { pendingRequests.count }
    func clear() { pendingRequests.removeAll() }
}
