//
//  JJWebWhiteList.swift
//  App4iOS
//
//  Created by Sijia on 2024/3/16.
//

import Foundation
import sijia_page_router

final class JJWebWhiteList: NSObject {
    @MainActor static let shared = JJWebWhiteList()

    // 白名单（正则）
    private static let whiteListPatterns = [
        #"^https?://(?:[a-z0-9-]+\.)*sijia\.com(?::[0-9]+)?(?=[/?#]|$)"#
    ]

    static func allows(_ url: String) -> Bool {
        guard URLComponents(string: url)?.host?.isEmpty == false else { return false }
        return whiteListPatterns.contains { pattern in
            url.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
        }
    }
}

extension JJWebWhiteList: JJRouteInterceptor {
    func intercept(_ request: SJPageRouteRequest) -> Bool {
        guard request.isWeb() else { return false }
        return !Self.allows(Self.webURL(for: request) ?? "")
    }

    static func webURL(for request: SJPageRouteRequest) -> String? {
        request.urlHeadPart == "sijia://web" ? request.queryString(forKey: "url") : request.url
    }
}
