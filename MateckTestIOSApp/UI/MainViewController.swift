//
//  ViewController.swift
//  MateckTestIOSApp
//
//  Created by Định Nguyễn on 19/9/25.
//

import UIKit

class MainViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        // Do any additional setup after loading the view.
    }
    
    @IBAction func presentInfoDeviceScreen(_ sender: Any) {
        let vc = InfoDeviceViewController()
        self.navigationController?.pushViewController(vc, animated: true)
    }
    
    @IBAction func presentInfoUserScreen(_ sender: Any) {
        let vc = InfoUserViewController()
        self.navigationController?.pushViewController(vc, animated: true)
    }
}

