//
//  JJPageFactory.swift
//  App4iOS
//
//  Created by Sijia on 2024/3/16.
//

import UIKit
import sijia_page_router

@MainActor
class JJPageFactory: NSObject {
    
    @objc static func createNativeViewController(pageRouteRequest: SJPageRouteRequest) -> UIViewController? {
        // url
        let urlHead = pageRouteRequest.urlHeadPart
        
        //
        if urlHead == "sijia://native/main" {
            JJPageRouter.backToRootViewController()
            if let tab = pageRouteRequest.queryString(forKey: "tab") {
                if JJPageRouter.rootViewController() != nil {
                    switch tab {
                    case "space_overview":
                        // 空间概览
                        break
                    case "customer_flow":
                        // 有数分析
                        break
                    default: 
                        // WILogManager.e("sijia://main, tab is \(tab)", extra: nil, module: "R")
                        break
                    }
                }
            } else {
                // WILogManager.e("tab is nil", extra: nil, module: "R")
            }
        } else if urlHead == "sijia://native/test" || urlHead == "sijia://native/pages/Test01" {
            return RouteTestNativeViewController(pageRouteRequest: pageRouteRequest)
        } else if urlHead == "sijia://native/xxx" {
//            let vc = WIBindServiceRecordViewController()
//            vc.setPageRouteRequest(pageRouteRequest)
//            return vc
        }
        return nil;
    }
}
