//
//  JJNativeViewController.swift
//  App4iOS
//
//  Created by Sijia on 2024/3/17.
//

import UIKit
import sijia_page_router

class JJNativeViewController: SJNativeViewController {
    private let pageTypeBadge = JJPageTypeBadge(title: "Native")
    
    convenience init(pageRouteRequest: SJPageRouteRequest) {
        self.init(pageId: UUID().uuidString, pageRouteRequest: pageRouteRequest)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        pageTypeBadge.install(in: view)
    }
}
