//
//  InfoUserViewController.swift
//  MateckTestIOSApp
//
//  Created by Định Nguyễn on 19/9/25.
//

import UIKit
import Combine

class InfoUserViewController: UIViewController {

    @IBOutlet weak var tableView: UITableView!
    
    private var viewModel = InfoUserViewModel()
    private var cancellables = Set<AnyCancellable>()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupNavigationBar()
        setupTableView()
        bindViewModel()
        viewModel.getListUser(complete: { [weak self] in
            guard let self = self else { return }
            DispatchQueue.main.async {
                self.tableView.reloadData()
            }
        })
    }

    private func setupNavigationBar() {
        navigationItem.title = "Thông tin người dùng"
    }
    
    private func setupTableView() {
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UINib(nibName: "InfoUserTableViewCell", bundle: nil), forCellReuseIdentifier: "InfoUserTableViewCell")
        tableView.estimatedRowHeight = 56
        tableView.rowHeight = UITableView.automaticDimension
    }

    private func bindViewModel() {
        viewModel.$listUser
            .receive(on: RunLoop.main)
            .sink { [weak self] newUsers in
                guard let self = self else { return }
                for (index, _) in newUsers.enumerated() {
                    let indexPath = IndexPath(row: index, section: 0)
                    if let cell = self.tableView.cellForRow(at: indexPath) as? InfoUserTableViewCell {
                        cell.changeStyleActiveStatus(isActive: newUsers[indexPath.row].activeStatus ?? false)
                    }
                }
            }
            .store(in: &cancellables)
    }
}

extension InfoUserViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return viewModel.listUser.count
    }
    
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: "InfoUserTableViewCell", for: indexPath) as? InfoUserTableViewCell else {
            return UITableViewCell()
        }
        let user = viewModel.listUser[indexPath.row]
        cell.setupCell(user: user)
        cell.changeStatusActive = { [weak self] in
            guard let self = self else { return }
            self.viewModel.changeStatus(at: indexPath.row)
        }
        return cell
    }
}


