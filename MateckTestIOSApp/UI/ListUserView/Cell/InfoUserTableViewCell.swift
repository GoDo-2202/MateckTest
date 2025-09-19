//
//  InfoUserTableViewCell.swift
//  MateckTestIOSApp
//
//  Created by Định Nguyễn on 19/9/25.
//

import UIKit

class InfoUserTableViewCell: UITableViewCell {

    @IBOutlet weak var lbName: UILabel!
    @IBOutlet weak var lbAge: UILabel!
    @IBOutlet weak var lbGender: UILabel!
    @IBOutlet weak var lbDescription: UILabel!
    @IBOutlet weak var btnActiveStatus: UIButton!
    
    var changeStatusActive: (() -> Void)?
    
    override func awakeFromNib() {
        super.awakeFromNib()
        self.selectionStyle = .none
    }
    
    func setupCell(user: UserModel) {
        lbName.isHidden = false
        lbAge.isHidden = false
        lbGender.isHidden = false
        lbDescription.isHidden = false
        lbName.attributedText = makeBoldPrefix(prefix: "Named:", value: user.name ?? "")
        lbAge.attributedText = makeBoldPrefix(prefix: "Age:", value: "\(user.age ?? 18)")
        lbGender.attributedText = makeBoldPrefix(prefix: "Gender:", value: user.gender ?? "Unknown")
        lbDescription.attributedText = makeBoldPrefix(prefix: "Description:", value: user.description ?? "Unknown")
        changeStyleActiveStatus(isActive: user.activeStatus ?? false)
    }

    private func makeBoldPrefix(prefix: String, value: String) -> NSAttributedString {
        let boldAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.boldSystemFont(ofSize: 15)
        ]
        let normalAttributes: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 15)
        ]
        
        let result = NSMutableAttributedString(string: "\(prefix) ", attributes: boldAttributes)
        result.append(NSAttributedString(string: value, attributes: normalAttributes))
        return result
    }
    
    func changeStyleActiveStatus(isActive: Bool) {
        btnActiveStatus.setTitle(isActive ? "Active" : "Inactive", for: .normal)
        btnActiveStatus.tintColor = .white
        btnActiveStatus.backgroundColor = isActive ? .systemBlue : .gray
    }
    
    @IBAction func pressActiveStatus(_ sender: Any) {
        changeStatusActive?()
    }
}
