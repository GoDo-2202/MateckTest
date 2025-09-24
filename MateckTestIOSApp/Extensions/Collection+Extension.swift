//
//  Collection+Extension.swift
//  MateckTestIOSApp
//
//  Created by Định Nguyễn on 25/9/25.
//

extension Collection {
    subscript(safe index: Index) -> Element? {
        return indices.contains(index) ? self[index] : nil
    }
}
