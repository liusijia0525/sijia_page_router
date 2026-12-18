//
//  JJNavigationController.swift
//  App4iOS
//
//  Created by Sijia on 2024/3/17.
//

import UIKit
import Flutter
import sijia_page_router

class JJNavigationController: SJNavigationController {
    var keepsNavigationBarHidden = false

    override var childForStatusBarStyle: UIViewController? { topViewController }

    override func navigationController(_ navigationController: UINavigationController, willShow viewController: UIViewController, animated: Bool) {
        super.navigationController(navigationController, willShow: viewController, animated: animated)
        navigationController.setNavigationBarHidden(
            keepsNavigationBarHidden || viewController is FlutterViewController,
            animated: animated
        )
    }
}

// MARK: - remove

extension UINavigationController {
    
    func removeVC(vc: UIViewController?) {
        if vc == nil {
            return
        }
        var vcs = self.viewControllers
        for (index, item) in vcs.enumerated().reversed() {
            if item == vc {
                vcs.remove(at: index)
                break
            }
        }
        self.setViewControllers(vcs, animated: true)
    }
    
    func removeMultiVC(list: [UIViewController?]) {
        var vcs = self.viewControllers
        for (index, item) in vcs.enumerated().reversed() {
            for i in 0..<list.count {
                if list[i] == nil {
                    continue
                }
                if item == list[i] {
                    vcs.remove(at: index)
                }
            }
        }
        self.setViewControllers(vcs, animated: true)
    }
    
    func remainFirstAndLast() {
        if let rootVC = self.viewControllers.first, let lastVC = self.viewControllers.last {
            var vcs = [UIViewController]()
            vcs.append(rootVC)
            vcs.append(lastVC)
            self.setViewControllers(vcs, animated: true)
        }
    }
}
