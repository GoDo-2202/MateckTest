//
//  InfoDeviceViewModel.swift
//  MateckTestIOSApp
//
//  Created by Định Nguyễn on 19/9/25.
//

import UIKit
import Foundation

protocol InfoDeviceViewModelProtocol {
    var deviceName: String { get set }
    var systemVersion: String { get set }
    var batteryLevel: String { get }
    var listInfoDeviceData: [String] { get set }
    var onUpdate: (() -> Void)? { get set }
    
    func getDeviceFreeDataAfter3seconds()
    func getBatteryLevelAfter6seconds()
}

class InfoDeviceViewModel: InfoDeviceViewModelProtocol {
    var deviceName: String = UIDevice.current.name
    
    var listInfoDeviceData: [String] = []
    
    private lazy var listQueue: DispatchQueue = {
        return DispatchQueue(label: "com.MatechTest.device.listQueue")
    }()
    
    private var isRunning: Bool = false
    
    var onUpdate: (() -> Void)?
    
    var systemVersion: String = "\(Constants.iosTitle) \(UIDevice.current.systemVersion)"
    
    var batteryLevel: String {
        let lever = UIDevice.current.batteryLevel
        if lever < 0 { return "Unknown" }
        return "\(Int(UIDevice.current.batteryLevel * Constants.percentHundred))%"
    }
    
    func getBatteryLevelAfter6seconds() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 6) {
            let batteryLevel = self.batteryLevel
            print("Pin sau 6s: \(batteryLevel)")
        }
    }
    
    func getDeviceFreeDataAfter3seconds() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            let freeData = self.getFreeData() ?? "Unknown"
            print("Free data sau 3s: \(freeData)")
        }
    }
    
    private func getFreeData() -> String? {
        do {
            let attributes = try FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory())
            if let freeSpace = attributes[FileAttributeKey.systemFreeSize] as? NSNumber {
                let formatter = ByteCountFormatter()
                formatter.allowedUnits = [.useGB, .useMB]
                formatter.countStyle = .file
                return formatter.string(fromByteCount: freeSpace.int64Value)
            }
        } catch {
            print(error)
        }
        return nil
    }
    
    func fetchData() {
        isRunning = true
        self.loopFetchData()
    }
    
    func stopFetchData() {
        isRunning = false
    }
    
    private func appendToList(_ item: String) {
        listQueue.async { [weak self] in
            self?.listInfoDeviceData.append(item)
        }
    }
    
    private func loopFetchData() {
        guard isRunning else { return }
        let group = DispatchGroup()
        var freeDataString = ""
        var batteryLevelString = ""
        
        group.enter()
        DispatchQueue.global(qos: .background).asyncAfter(deadline: .now() + 3) {
            let freeData = self.getFreeData() ?? "Unknown"
            freeDataString = "Free data: \(freeData)"
            print(freeDataString)
            group.leave()
        }
        
        group.enter()
        DispatchQueue.global(qos: .background).asyncAfter(deadline: .now() + 6) {
            let batteryLevel = self.batteryLevel
            batteryLevelString = "Pin: \(batteryLevel)"
            print(batteryLevelString)
            group.leave()
        }
        
        group.notify(queue: DispatchQueue.global(qos: .background)) { [weak self] in
            guard let self = self else { return }
            let result = "\(freeDataString) - \(batteryLevelString)"
            self.appendToList(result)
            print("Add list success \(result)")
            self.checkSenddata()
            self.onUpdate?()
            self.loopFetchData()
        }
    }
    
    private func checkSenddata() {
        if listInfoDeviceData.count > 5 {
            sendToServer()
        }
    }
    
    private func sendToServer() {
        self.listInfoDeviceData.removeAll()
        guard let url = URL(string: "https://jsonplaceholder.typicode.com/posts") else {
            return
        }
        let payload: [String: Any] = [
            "deviceInfo": listInfoDeviceData
        ]

        guard let jsonData = try? JSONSerialization.data(withJSONObject: payload) else {
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = jsonData

        let task = URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            guard let self = self else { return }

            if let error = error {
                print("Error: \(error.localizedDescription)")
                return
            }

            if let httpResponse = response as? HTTPURLResponse {
                print("Status: \(httpResponse.statusCode)")
            }

            if let data = data, let jsonString = String(data: data, encoding: .utf8) {
                print("Response: \(jsonString)")
            }
            self.listInfoDeviceData.removeAll()
        }
        task.resume()
    }
}
