//
//  InfoDeviceViewController.swift
//  MateckTestIOSApp
//
//  Created by Định Nguyễn on 19/9/25.
//

import UIKit

class InfoDeviceViewController: UIViewController {
    @IBOutlet weak var tableView: UITableView!
    
    private var viewModel = InfoDeviceViewModel()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        UIDevice.current.isBatteryMonitoringEnabled = true
        setupNavigationBar()
        setupTableView()
//        viewModel.getDeviceFreeDataAfter3seconds()
//        viewModel.getBatteryLevelAfter6seconds()
        viewModel.onUpdate = { [weak self] in
            guard let self = self else { return }
            DispatchQueue.main.async {
                self.tableView.reloadData()
            }
        }
    }
    
    private func setupNavigationBar() {
        navigationItem.title = "Thông tin thiết bị"
    }
    
    private func setupTableView() {
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UINib(nibName: "InfoDeviceTableViewCell", bundle: nil), forCellReuseIdentifier: "InfoDeviceTableViewCell")
        tableView.estimatedRowHeight = 56
        tableView.rowHeight = UITableView.automaticDimension
    }

    
    @IBAction func handleStartGetDataDevice(_ sender: Any) {
        UIDevice.current.isBatteryMonitoringEnabled = true
        viewModel.fetchData()
    }
    @IBAction func handleStopGetDataDevice(_ sender: Any) {
        UIDevice.current.isBatteryMonitoringEnabled = false
        viewModel.stopFetchData()
    }
}

extension InfoDeviceViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.listInfoDeviceData.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "InfoDeviceTableViewCell", for: indexPath) as? InfoDeviceTableViewCell else {
            return UITableViewCell()
        }
        cell.setupCell(title: viewModel.listInfoDeviceData[indexPath.row])
        return cell
    }
}
