//
//  JJURLSchemeHandler.swift
//  Sijia
//
//  Created by Sijia on 2024/10/11.
//

import Foundation
import UIKit
import WebKit
import CoreServices
import sijia_base_kit

public let WIWKURLSchemeHandlerScheme = "whaleoffline"
public let WIWKURLLocalPath = "/offlineWeb"

public class JJURLSchemeHandler: NSObject, WKURLSchemeHandler {
    
    private var dataTask: URLSessionDataTask?
    private let cachedFolderPath = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true).first?.appending(WIWKURLLocalPath)
    
    public func webView(_ webView: WKWebView, start urlSchemeTask: WKURLSchemeTask) {
        let request = urlSchemeTask.request
        guard let requestUrl = request.url, let scheme = requestUrl.scheme, scheme == WIWKURLSchemeHandlerScheme else {
            urlSchemeTask.didFailWithError(NSError(domain: "com.example.customurlschemehandler", code: -1, userInfo: nil))
            return
        }
        
        if let localFilePath = getLocalFilePath(for: requestUrl),
           let data = try? Data(contentsOf: URL(fileURLWithPath: localFilePath)) {
            if localFilePath.hasSuffix("html") {
                if let fileString = String(data: data, encoding: .utf8) {
                    let replacedString = JJWebOfflineManager.shared.replaceWebPrefixWithLocalPrefix(fileString, requestUrl)
                    SJLogUtils.logI("=====offlineWeb=====:html字符串替换成功", extra: nil, tag: "PageRouter")
                    if let replacedData = replacedString.data(using: .utf8) {
                        let response = URLResponse(url: requestUrl, mimeType: mimeType(for: localFilePath), expectedContentLength: replacedData.count, textEncodingName: nil)
                        urlSchemeTask.didReceive(response)
                        urlSchemeTask.didReceive(replacedData)
                        urlSchemeTask.didFinish()
                        return
                    }
                }
            }
            
            let response = URLResponse(url: requestUrl, mimeType: mimeType(for: localFilePath), expectedContentLength: data.count, textEncodingName: nil)
            urlSchemeTask.didReceive(response)
            urlSchemeTask.didReceive(data)
            urlSchemeTask.didFinish()
            return
        }
        
        // 还原为https地址
        var urlComponents = URLComponents(string: requestUrl.absoluteString)
        urlComponents?.scheme = "https"
        if let originalUrl = urlComponents?.url {
            dataTask = URLSession.shared.dataTask(with: originalUrl) {(data, response, error) in
                if error != nil {
                    urlSchemeTask.didFailWithError(error!)
                    return
                }
                if let data = data {
                    let response = URLResponse(url: requestUrl, mimeType: "text/html", expectedContentLength: data.count, textEncodingName: nil)
                    urlSchemeTask.didReceive(response)
                    urlSchemeTask.didReceive(data)
                    urlSchemeTask.didFinish()
                }
            }
            dataTask?.resume()
        }
    }
    
    public func webView(_ webView: WKWebView, stop urlSchemeTask: WKURLSchemeTask) {
        dataTask?.cancel()
        dataTask = nil
    }
    
    private func getLocalFilePath(for url: URL) -> String? {
        guard let host = url.host else {
            return nil
        }
        let path = url.path
        let fileExtension = url.pathExtension
        
        if fileExtension.isEmpty || fileExtension == "html" {
            if let localHtmlPath = JJWebOfflineManager.shared.getLocalHtmlPath(webUrl: host.appending(path)),
               let filePath = cachedFolderPath?.appendingFormat("/%@%@", host, localHtmlPath),
               FileManager.default.fileExists(atPath: filePath) {
                return filePath
            }
        } else {
            if let filePath = cachedFolderPath?.appending(String(format: "/%@%@", host, path)),
               FileManager.default.fileExists(atPath: filePath) {
                return filePath
            }
        }
        return nil
    }
    
    private func mimeType(for path: String) -> String {
        let pathExtension = URL(fileURLWithPath: path).pathExtension
        if let uti = UTTypeCreatePreferredIdentifierForTag(kUTTagClassFilenameExtension, pathExtension as NSString, nil)?.takeRetainedValue(),
            let mimeType = UTTypeCopyPreferredTagWithClass(uti, kUTTagClassMIMEType)?.takeRetainedValue() {
            return mimeType as String
        }
        return "application/octet-stream"
    }
}
