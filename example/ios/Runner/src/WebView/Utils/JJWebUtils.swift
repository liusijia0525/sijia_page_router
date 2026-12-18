//
//  JJWebUtils.swift
//  Sijia
//
//  Created by Sijia on 2024/10/11.
//

import Foundation
import sijia_base_kit

public class JJWebUtils : NSObject {
    
    // Trimming
    public static func trim(_ str: String) -> String {
        var result = str.trimmingCharacters(in: CharacterSet.whitespaces)
        result = result.trimmingCharacters(in: CharacterSet.newlines)
        return result
    }
    
    // Json 转 Model
    public static func decodeJsonDataToModel<T: Decodable>(_ data: Data, type: T.Type) -> T? {
        let decoder = JSONDecoder()
        do {
            let model = try decoder.decode(T.self, from: data)
            return model
        } catch {
            SJLogUtils.logE(String(describing: error), extra: nil, tag: "PageRouter")
            return nil
        }
    }
    
    // Dictionary 转 Json , 并转换为单行
    public static func getJsonDataFromDictionary(_ dictionary: [String : Any]) -> Data? {
        do {
            let data = try JSONSerialization.data(withJSONObject: dictionary, options:[])
            return data
        } catch {
            SJLogUtils.logE(String(describing: error), extra: nil, tag: "PageRouter")
            return nil
        }
    }
    
    // Model 转 Json
    public static func getJsonDataFromModel<T>(_ model: T) -> Data? where T : Encodable {
        let encoder = JSONEncoder()
        do {
            let data = try encoder.encode(model)
            return data
        } catch {
            SJLogUtils.logE(String(describing: error), extra: nil, tag: "PageRouter")
            return nil
        }
    }

    // Json 转 Dictionary
    public static func getDictionaryFromJsonData(_ data: Data) -> [String : Any]? {
        do {
            let dictionary = try JSONSerialization.jsonObject(with: data, options: []) as? [String : Any]
            return dictionary
        } catch {
            SJLogUtils.logE(String(describing: error), extra: nil, tag: "PageRouter")
            return nil
        }
    }
    
}
