//
//  UserModel.swift
//  MateckTestIOSApp
//
//  Created by Định Nguyễn on 19/9/25.
//
import Foundation

struct UserModel {
    var id: String
    var name: String?
    var age: Int?
    var gender: String?
    var description: String?
    var activeStatus: Bool?
    
    init(id: String, name: String? = nil, age: Int? = nil, gender: String? = nil, description: String? = nil, activeStatus: Bool? = nil) {
        self.id = id
        self.name = name
        self.age = age
        self.gender = gender
        self.description = description
        self.activeStatus = activeStatus
    }
    
    init() {
        self.id = UUID().uuidString
        let letters = "abcdefghijklmnopqrstuvwxyz"
        let length = Int.random(in: 5...8)
        self.name = String((0..<length).map { _ in letters.randomElement()! })
        self.age = Int.random(in: 18...100)
        self.gender = Bool.random() ? "male" : "female"
        self.description = UserModel.randomDescription()
        self.activeStatus = false
    }
}

extension UserModel {
    static func genRandomUsers(_ count: Int) -> [UserModel] {
        return (0..<count).map { _ in UserModel() }
    }
    
    static func randomDescription() -> String {
            let letters = "abcdefghijklmnopqrstuvwxyz "
            let length = Int.random(in: 200...400)
            
            var result = ""
            for i in 0..<length {
                // Thêm random ký tự
                result.append(letters.randomElement()!)
                
                // Thỉnh thoảng chèn xuống dòng để mô phỏng đoạn văn
                if i % Int.random(in: 30...60) == 0 && i != 0 {
                    result.append("\n")
                }
            }
            return result.trimmingCharacters(in: .whitespacesAndNewlines)
        }
}
