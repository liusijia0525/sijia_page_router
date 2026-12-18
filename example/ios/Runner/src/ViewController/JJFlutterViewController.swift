//
//  JJFlutterViewController.swift
//  Runner
//
//  Created by Sijia on 2026/11/30.
//

import Flutter
import UIKit
import sijia_page_router

class JJFlutterViewController: SJFlutterViewController {
    private let pageTypeBadge = JJPageTypeBadge(title: "Flutter")

    init(pageId: String = UUID().uuidString, pageRouteRequest: SJPageRouteRequest) {
        let engine = JJFlutterEngineManager.makeEngine(initialRoute: pageId)
        super.init(pageId: pageId, pageRouteRequest: pageRouteRequest, engine: engine)
    }

    @available(*, unavailable)
    required init(coder: NSCoder) {
        fatalError("Use init(pageId:pageRouteRequest:)")
    }

    override var preferredStatusBarStyle: UIStatusBarStyle {
        getRouteRequest().options.darkStatusBar ? .darkContent : .lightContent
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        pageTypeBadge.install(in: view)
    }
}
