//
//  JJJsBridgeCall.swift
//  Sijia
//
//  Created by Sijia on 2024/10/11.
//

import Foundation

public typealias JJJsBridgeCallBlock = (JJWebView?, Dictionary<String, Any>) -> String?

public enum JJJsBridgeCallType {
    case syncCall
    case asyncCall
}

public class JJJsBridgeCall {

    let action : String
    let callType : JJJsBridgeCallType
    var callback : JJJsBridgeCallBlock?

    public init(action: String, callType: JJJsBridgeCallType, callback: JJJsBridgeCallBlock?) {
        self.action = action
        self.callType = callType
        self.callback = callback
    }
    
    func onSyncAction(webView: JJWebView?, jsMap: Dictionary<String, Any>) -> String? {
        return callback?(webView, jsMap)
    }
    
    func onAsyncAction(webView: JJWebView?, jsMap: Dictionary<String, Any>) {
        let _ = callback?(webView, jsMap)
    }
    
}
