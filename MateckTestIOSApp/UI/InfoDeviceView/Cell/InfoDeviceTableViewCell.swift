//
//  InfoDeviceTableViewCell.swift
//  MateckTestIOSApp
//
//  Created by Định Nguyễn on 19/9/25.
//

import UIKit

class InfoDeviceTableViewCell: UITableViewCell {

    @IBOutlet weak var lbTitle: UILabel!
    
    override func awakeFromNib() {
        super.awakeFromNib()
        // Initialization code
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)

        // Configure the view for the selected state
    }
    
    func setupCell(title: String) {
        lbTitle.text = title
    }
}
