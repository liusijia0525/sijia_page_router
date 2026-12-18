//
//  JJProcessPoolManager.swift
//  Sijia
//
//  Created by Sijia on 2024/10/11.
//

import Foundation
import WebKit

@MainActor
public class JJProcessPoolManager {
    
    public static let shared = JJProcessPoolManager()
    
    let processPool : WKProcessPool
    
    private init() {
        processPool = WKProcessPool()
    }
    
    public func getProcessPool() -> WKProcessPool {
        return processPool
    }
}
