//
//  JJWebOfflineManager.swift
//  Sijia
//
//  Created by Sijia on 2024/10/11.
//

import Foundation
import SSZipArchive
import sijia_base_kit

@MainActor
public class JJWebOfflineManager: NSObject {
    
    public static let shared = JJWebOfflineManager()
    
    private override init() {super.init()}
    
    private let offlineWebQueue = DispatchQueue(label: "offline.web")
    
    /// 当前配置项中的离线包信息
    private var offlineModelMap : [String : JJWebOfflineConfig] = [:]
    
    /// 离线包是否存在
    /// - Parameter webUrl: 需要查询的webUrl
    public func ifOfflineWebExist(_ webUrl: String) -> Bool {
        
        
        if offlineModelMap.contains(where: { $0.key == webUrl }) {
            return true
        }
        
        return false
    }
    
    /// 获取本地Html文件路径
    /// - Parameter webPath: URL地址的Path
    public func getLocalHtmlPath(webUrl: String) -> String? {
        if let model = offlineModelMap[webUrl],
           let localHtmlPath = model.localHtmlPath {
            return localHtmlPath
        }
        return nil
    }
    
    /// 资源URL前缀改为本地资源前缀
    /// - Parameters:
    ///   - htmlString: 主html文件内容
    ///   - webUrl: URL地址的Path+host
    public func replaceWebPrefixWithLocalPrefix(_ htmlString:String, _ url: URL) -> String {
        var res : String = htmlString
        let webUrl = (url.host ?? "") + url.path
        if let dic = offlineModelMap.first(where: { $0.value.webUrl == webUrl }) {
            let model = dic.value as JJWebOfflineConfig
            if let resURLPrefix = model.resURLPrefix,
               let resLocalPrefix = model.resLocalPrefix {
                res = res.replacingOccurrences(of: resURLPrefix, with: resLocalPrefix)
            }
        }
        
        return res
    }
    
    /// 更新离线包
    /// offlineMap属性中保存了当前配置的离线包信息
    /// - Parameter data: 配置中心配置
    public func updateOfflineZip(_ data:Dictionary<String, Any>) {
        offlineModelMap.removeAll()
        
        if let offlinePackageArray = data["webList"] as? [Dictionary<String, Any>] {
            for offlinePackage in offlinePackageArray {
                
                do {
                    let configData = try JSONSerialization.data(withJSONObject: offlinePackage, options: [])
                    let offlineConfigModel = try JSONDecoder().decode(JJWebOfflineConfig.self, from: configData)
                    
                    if let webUrl = offlineConfigModel.webUrl {
                        offlineModelMap[webUrl] = offlineConfigModel
                        
                        if let newMD5 = offlineConfigModel.bundleMd5,
                           let existedMD5 = getMD5WithWebUrl(webUrl),
                           existedMD5 == newMD5 {
                            SJLogUtils.logI("=====offline=====:MD5重合，不更新离线包，MD5:\(existedMD5)", extra: nil, tag: "PageRouter")
                            continue
                        }
                        // 开始下载解压
                        downloadZipAndUnzip(offlineConfigModel)
                        
                    }
                } catch {
                }
            }
        }
    }
    
    /**
     - 音视频质检
        - 解压路径：.dd/offlineWeb/h5.example.com
        - 本地离线包路径：(首个HTML & 静态资源文件夹)
            .dd/offlineWeb/h5.example.com/cast/index.html
            .dd/offlineWeb/h5.example.com/cast/js/5818.js
     
            ...
     - WAC
        - 解压路径：.dd/offlineWeb/cdn.example.com
        - 本地离线包路径：(首个HTML & 静态资源文件夹)
            .dd/offlineWeb/cdn.example.com/production/index.html
     
     */
    private func downloadZipAndUnzip(_ model: JJWebOfflineConfig) {
        guard let webUrlString = model.webUrl,
              let urlString = model.htmlIndexUrl,
              let webUrl = URL(string: urlString),
              let webHost = webUrl.host,
              let downloadString = model.bundleURL,
              let downloadUrl = URL(string: downloadString),
              let md5 = model.bundleMd5 else {
            SJLogUtils.logI("=====offlineWeb=====: 配置属性缺失，下载离线包失败", extra: nil, tag: "PageRouter")
            return
        }
        
        guard let documentPath = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true).first else {
            return
        }
        
        let unzipPath = documentPath + WIWKURLLocalPath + "/" + webHost
        
        SJLogUtils.logI("=====offlineWeb=====: 开始下载离线压缩包", extra: nil, tag: "PageRouter")
        offlineWebQueue.async {
            let fileManager = FileManager.default
            // 创建目录
            if !fileManager.fileExists(atPath: unzipPath) {
                SJLogUtils.logI("======offlineWeb======: 离线包目录不存在，创建目录: \(unzipPath)", extra: nil, tag: "PageRouter")
                try? fileManager.createDirectory(atPath: unzipPath, withIntermediateDirectories: true)
            } else {
                SJLogUtils.logI("======offlineWeb======: 离线包目录已存在: \(unzipPath)", extra: nil, tag: "PageRouter")
            }
            
            let request = URLRequest(url: downloadUrl)
            let task = URLSession.shared.downloadTask(with: request) { location, response, error in
                SJLogUtils.logI("=====offlineWeb=====: 下载成功，location:\(location?.path ?? "nil"), response:\(response?.description ?? "nil"), error:\(error?.localizedDescription ?? "nil")", extra: nil, tag: "PageRouter")
                if let location = location {
                    let unzipSuccess = SSZipArchive.unzipFile(atPath: location.path, toDestination: unzipPath)
                    SJLogUtils.logI("=====offlineWeb=====: 解压结束，result:\(unzipSuccess)", extra: nil, tag: "PageRouter")
                    
                } else {
                    SJLogUtils.logI("=====offlineWeb=====: 下载失败，error:\(error?.localizedDescription ?? "nil")", extra: nil, tag: "PageRouter")
                }
                
            }
            task.resume()
        }
        
        saveUrlWithMD5(webUrlString, md5)
    }
    
    private func saveUrlWithMD5(_ webUrlString:String, _ md5:String) {
        UserDefaults.standard.set(md5, forKey: webUrlString)
        SJLogUtils.logI("=====offline=====:webUrl:\(webUrlString), md5:\(md5)", extra: nil, tag: "PageRouter")
    }
    
    private func getMD5WithWebUrl(_ webUrlString:String) -> String? {
        SJLogUtils.logI("=====offline=====:GetMD5 webUrl:\(webUrlString)", extra: nil, tag: "PageRouter")
        if let md5 = UserDefaults.standard.value(forKey: webUrlString) as? String {
            return md5
        }
        return nil
    }
    
}

class JJWebOfflineConfig: Decodable {
    
    var bundleMd5: String?
    var bundleURL: String?
    var resURLPrefix: String?
    var resLocalPrefix: String?
    var htmlIndexUrl: String?           // https://h5.example.com/cast/index
    var localHtmlPath: String?
    var webUrl: String? {               /// host + path // h5.example.com/cast/index
        get {
            if let urlString = htmlIndexUrl,
               let url = URL(string: urlString),
               let host = url.host {
                return host + url.path
            }
            return nil
        }
    }

    enum CodingKeys: String, CodingKey {
        case bundleMd5 = "bundle_md5"
        case bundleURL = "bundle_url"
        case resURLPrefix = "res_url_prefix"
        case resLocalPrefix = "res_local_prefix"
        case htmlIndexUrl = "html_index_url"
        case localHtmlPath = "local_html_path"
    }
}
