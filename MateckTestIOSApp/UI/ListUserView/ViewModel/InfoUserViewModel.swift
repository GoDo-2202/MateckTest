//
//  InfoUserViewModel.swift
//  MateckTestIOSApp
//
//  Created by Định Nguyễn on 19/9/25.
//

import Foundation
import Combine

protocol InfoUserViewModelProtocol {
    var listUser: [UserModel] { get set }
    func getListUser(complete: @escaping () -> Void)
    func changeStatus(at index: Int)
}

class InfoUserViewModel: InfoUserViewModelProtocol {
    @Published var listUser: [UserModel] = []
    var previousListUser: [UserModel] = []
    
    func getListUser(complete: @escaping () -> Void) {
        listUser = UserModel.genRandomUsers(30)
        complete()
    }
    
    func changeStatus(at index: Int) {
        guard index < listUser.count else { return }
        NotificationServiceChat.shared.localNotification.triggerLocalNotification(from: listUser[index])
        listUser[index].activeStatus?.toggle()
    }
}
