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
    private var lastNotificationTime: TimeInterval = 0
    private var notificationCountInCurrentSecond = 0
    private var currentSecondTimestamp: TimeInterval = 0
    
    private let maxNotificationsPerSecond = 10
    private let throttleDelay: TimeInterval = 0.05
    private let maxBatchSize = 10
    
    static let notiLocal = "NOTI_LOCAL"
    
    // Queue phù hợp theo version iOS
    private var notificationQueueActor: NotificationQueueActor?
    private var notificationQueueLegacy: NotificationQueueLegacy?
    
    init() {
        if #available(iOS 15.0, *) {
            self.notificationQueueActor = NotificationQueueActor()
        } else {
            self.notificationQueueLegacy = NotificationQueueLegacy()
        }
    }
    
    // MARK: - Public API
    func triggerLocalNotification(from message: UserModel) {
        let content = UNMutableNotificationContent()
        content.title = message.name ?? "Unknown"
        content.body = message.description ?? "Unknown"
        content.sound = UNNotificationSound.default
        content.threadIdentifier = "chat_detail"
        
        let identifier = UUID().uuidString
        sendLocalNotification(content: content, identifier: identifier, senderName: "Godo")
    }
    
    // MARK: - Gửi local notification
    private func sendLocalNotification(
        content: UNMutableNotificationContent,
        identifier: String,
        senderName: String?
    ) {
        var personNameComponents = PersonNameComponents()
        personNameComponents.nickname = senderName
        
        setupNotificationContent(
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
        let avatar = INImage(imageData: imageData)
        
        let senderPerson = INPerson(
            personHandle: INPersonHandle(value: "", type: .unknown),
            nameComponents: personNameComponents,
            displayName: personNameComponents.nickname,
            image: isShowAvatar ? avatar : nil,
            contactIdentifier: nil,
            customIdentifier: nil,
            isMe: false,
            suggestionType: .none
        )
        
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
        
        let interaction = INInteraction(intent: intent, response: nil)
        interaction.direction = .incoming
        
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
        do { try await interaction.donate() } catch {
            print("⚠️ Interaction donate error: \(error)")
        }
        
        let finalContent: UNMutableNotificationContent
        if let provider = interaction.intent as? UNNotificationContentProviding,
           let updated = try? content.updating(from: provider) as? UNMutableNotificationContent {
            finalContent = updated
        } else {
            finalContent = content
        }
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 5, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: finalContent, trigger: trigger)
        triggerNotification(request)
    }
    
    // MARK: - Trigger Notification with Throttling
    func triggerNotification(_ request: UNNotificationRequest) {
        Task {
            let now = Date().timeIntervalSince1970
            let currentSecond = floor(now)
            
            if currentSecond != currentSecondTimestamp {
                currentSecondTimestamp = currentSecond
                notificationCountInCurrentSecond = 0
                
                let isEmpty = await self.isQueueEmpty()
                if !isEmpty {
                    await sendBatchNotifications()
                }
            }
            
            await cleanupPendingNotificationsIfNeeded()
            
            if await self.getQueueCount() >= 100 {
                await self.removeFirstFromQueue()
                print("⚠️ Queue full → removing oldest notification")
            }
            
            await addToQueue(request)
            notificationCountInCurrentSecond += 1
            
            if notificationCountInCurrentSecond <= maxNotificationsPerSecond {
                try? await Task.sleep(nanoseconds: UInt64(throttleDelay * 1_000_000_000))
                await sendBatchNotifications()
            }
        }
    }
    
    // MARK: - Queue helpers
    private func addToQueue(_ request: UNNotificationRequest) async {
        if #available(iOS 15.0, *), let q = notificationQueueActor {
            await q.add(request)
        } else {
            notificationQueueLegacy?.add(request)
        }
    }
    
    private func isQueueEmpty() async -> Bool {
        if #available(iOS 15.0, *), let q = notificationQueueActor {
            return await q.isEmpty
        } else {
            return await withCheckedContinuation { continuation in
                notificationQueueLegacy?.isEmpty { continuation.resume(returning: $0) }
            }
        }
    }
    
    private func getQueueCount() async -> Int {
        if #available(iOS 15.0, *), let q = notificationQueueActor {
            return await q.count
        } else {
            return await withCheckedContinuation { continuation in
                notificationQueueLegacy?.count { continuation.resume(returning: $0) }
            }
        }
    }
    
    private func removeFirstFromQueue() async {
        if #available(iOS 15.0, *), let q = notificationQueueActor {
            await q.removeFirst()
        } else {
            notificationQueueLegacy?.removeFirst()
        }
    }
    
    // MARK: - Cleanup pending system notifications
    private func cleanupPendingNotificationsIfNeeded() async {
        let pending = await UNUserNotificationCenter.current().pendingNotificationRequests()
        if pending.count >= 60 {
            let numberToRemove = pending.count - 50
            let identifiersToRemove = pending.prefix(numberToRemove).map { $0.identifier }
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: identifiersToRemove)
            print("🗑 Removed \(numberToRemove) pending notifications (keep <= 50)")
        }
    }
    
    // MARK: - Send batch
    func sendBatchNotifications() async {
        if #available(iOS 15.0, *), let queue = notificationQueueActor {
            let batch = await queue.nextBatch(maxBatchSize: maxBatchSize)
            for req in batch {
                try? await UNUserNotificationCenter.current().add(req)
            }
        } else if let queue = notificationQueueLegacy {
            await withCheckedContinuation { continuation in
                queue.nextBatch(maxBatchSize: maxBatchSize) { batch in
                    for req in batch {
                        UNUserNotificationCenter.current().add(req, withCompletionHandler: nil)
                    }
                    continuation.resume()
                }
            }
        }
    }
}


// MARK: - Queue cho iOS 15+ (actor)
@available(iOS 15.0, *)
actor NotificationQueueActor {
    let maxQueueSize = 100
    private var pendingRequests: [UNNotificationRequest] = []

    func add(_ request: UNNotificationRequest) {
        if pendingRequests.count >= maxQueueSize {
            pendingRequests.removeFirst()
            print("⚠️ Queue full → removed oldest notification.")
        }
        pendingRequests.append(request)
    }

    func nextBatch(maxBatchSize: Int) -> [UNNotificationRequest] {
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

// MARK: - Queue cho iOS < 15 (DispatchQueue)
class NotificationQueueLegacy {
    let maxQueueSize = 100
    private var pendingRequests: [UNNotificationRequest] = []
    private let syncQueue = DispatchQueue(label: "com.example.notification.queue", attributes: .concurrent)

    func add(_ request: UNNotificationRequest) {
        syncQueue.async(flags: .barrier) {
            if self.pendingRequests.count >= self.maxQueueSize {
                self.pendingRequests.removeFirst()
                print("⚠️ Queue full → removed oldest notification.")
            }
            self.pendingRequests.append(request)
        }
    }

    func nextBatch(maxBatchSize: Int, completion: @escaping ([UNNotificationRequest]) -> Void) {
        syncQueue.async(flags: .barrier) {
            let batchSize = min(self.pendingRequests.count, maxBatchSize)
            let batch = Array(self.pendingRequests.prefix(batchSize))
            self.pendingRequests.removeFirst(batchSize)
            completion(batch)
        }
    }

    func removeFirst() {
        syncQueue.async(flags: .barrier) {
            if !self.pendingRequests.isEmpty {
                self.pendingRequests.removeFirst()
            }
        }
    }

    func isEmpty(completion: @escaping (Bool) -> Void) {
        syncQueue.async {
            completion(self.pendingRequests.isEmpty)
        }
    }

    func count(completion: @escaping (Int) -> Void) {
        syncQueue.async {
            completion(self.pendingRequests.count)
        }
    }

    func clear() {
        syncQueue.async(flags: .barrier) {
            self.pendingRequests.removeAll()
        }
    }
}

