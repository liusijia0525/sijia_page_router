//
//  JJJsBridgeSupport.swift
//  Sijia
//
//  Created by Sijia on 2024/10/11.
//

import Foundation

public class JJJsBridgeSupport : NSObject {
    
    private var callList : [JJJsBridgeCall] = []
    private var callActionList : [String] = []

    //初始化
    public override init() {
        super.init()
        setupJSCall()
    }
    
    // MARK: - Private
    // 定义所有基础的JSCall（即所有基础能力）(与业务无关的)
    private func setupJSCall() {
        
    }
    
    private func addJsCallToList(_ jsBridgeCall: JJJsBridgeCall) {
        callList.append(jsBridgeCall)
        callActionList.append(getJsCallIdentifier(jsBridgeCall))
    }
    
    private func getJsCallIdentifier(_ jsBridgeCall: JJJsBridgeCall) -> String {
        return (jsBridgeCall.action + (jsBridgeCall.callType == .syncCall ? "syncCall" : "asyncCall"))
    }
    
    // MARK: - Public Methods
    // 额外新增 JSCall（新增JS能力）
    public func registerJsCall(jsCall : JJJsBridgeCall) {
        if !callActionList.contains(getJsCallIdentifier(jsCall)) {
            addJsCallToList(jsCall)
        }
    }

    public func registerJsCallList(_ jsCallList : [JJJsBridgeCall]) {
        for jsCall in jsCallList {
            registerJsCall(jsCall: jsCall)
        }
    }
    
    public func getJsCall(_ actionName: String, type: JJJsBridgeCallType) -> JJJsBridgeCall? {
        let call = callList.first(where: {$0.action == actionName && $0.callType == type})
        return call
    }
    
    public func containsCall(actionName: String, type: JJJsBridgeCallType) -> Bool {
        let identifier = actionName + (type == .syncCall ? "syncCall" : "asyncCall")
        return callActionList.contains(identifier)
    }
}

