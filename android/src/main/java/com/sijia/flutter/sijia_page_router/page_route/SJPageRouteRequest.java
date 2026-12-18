package com.sijia.flutter.sijia_page_router.page_route;

import android.net.Uri;
import android.os.Parcel;
import android.os.Parcelable;

import java.util.Collections;
import java.util.HashMap;
import java.util.Map;
import java.util.Set;

import io.flutter.plugin.common.MethodCall;

import com.sijia.flutter.sijia_base_kit.utils.SJMapParser;
import com.sijia.flutter.sijia_page_router.SJPageManager;
import com.sijia.flutter.sijia_page_router.utils.SJPageRouteLog;

/**
 * Open 信息
 */
public class SJPageRouteRequest implements Parcelable {
    private static final String TAG = "PageRouter";
    private static final String TAG1 = "SJPageRouteRequest";

    // Result Callback Interface
    public interface IResultCallback {
        void onResult(String name, Map<?, ?> info);
    }

    // Open Info
    private final String mUrl;
    private final Map<String, Object> mBody;
    private final SJPageRouteOptions mOptions;

    // Result Callback
    public String fromPageId;
    public String fromFuncId;
    public IResultCallback onResult;

    // 私有
    private String mUrlHeadPart;
    private String mUrlHostPath;
    private Map<String, String> mUrlQuery;
    private Map<String, Object> mAllQuery;

    public SJPageRouteRequest(String url) {
        mUrl = url;
        mBody = null;
        mOptions = new SJPageRouteOptions();
        fromPageId = null;
        fromFuncId = null;
    }

    public SJPageRouteRequest(String url, Map<String, Object> body) {
        mUrl = url;
        mBody = body;
        mOptions = new SJPageRouteOptions();
        fromPageId = null;
        fromFuncId = null;
    }

    public SJPageRouteRequest(MethodCall call) {
        this(call != null && call.arguments instanceof Map<?, ?> arguments ? arguments : Collections.emptyMap());
    }

    public SJPageRouteRequest(Map<?, ?> map) {
        mUrl = SJMapParser.getString(map, "url", "");
        mBody = new HashMap<>();
        Map<?, ?> body = SJMapParser.getMap(map, "body", Collections.emptyMap());
        for (Map.Entry<?, ?> entry : body.entrySet()) {
            if (entry.getKey() instanceof String) {
                mBody.put((String) entry.getKey(), entry.getValue());
            }
        }
        mOptions = new SJPageRouteOptions(SJMapParser.getMap(map, "options", null));
        String fromPageId = SJMapParser.getString(map, "fromPageId", "");
        if (!fromPageId.isEmpty()) {
            this.fromPageId = fromPageId;
        }
        String fromFuncId = SJMapParser.getString(map, "fromFuncId", "");
        if (!fromFuncId.isEmpty()) {
            this.fromFuncId = fromFuncId;
        }
    }

    protected SJPageRouteRequest(Parcel in) {
        mUrl = in.readString();
        mBody = in.readHashMap(HashMap.class.getClassLoader());
        mOptions = new SJPageRouteOptions(in.readHashMap(HashMap.class.getClassLoader()));
        String fromPageId = in.readString();
        if (fromPageId != null && !fromPageId.isEmpty()) {
            this.fromPageId = fromPageId;
        }
        String fromFuncId = in.readString();
        if (fromFuncId != null && !fromFuncId.isEmpty()) {
            this.fromFuncId = fromFuncId;
        }
    }

    public static final Creator<SJPageRouteRequest> CREATOR = new Creator<SJPageRouteRequest>() {
        @Override
        public SJPageRouteRequest createFromParcel(Parcel in) {
            return new SJPageRouteRequest(in);
        }

        @Override
        public SJPageRouteRequest[] newArray(int size) {
            return new SJPageRouteRequest[size];
        }
    };

    @Override
    public int describeContents() {
        return 0;
    }

    @Override
    public void writeToParcel(Parcel dest, int flags) {
        dest.writeString(mUrl);
        dest.writeMap(mBody);
        dest.writeMap(mOptions.toMap());
        dest.writeString(fromPageId);
        dest.writeString(fromFuncId);
    }

    /**
     * To map
     */
    public Map<String, Object> toMap() {
        Map<String, Object> map = new HashMap<>();
        if (mUrl != null) {
            map.put("url", mUrl);
        }
        if (mBody != null) {
            map.put("body", mBody);
        }
        if (mOptions != null) {
            map.put("options", mOptions.toMap());
        }
        if (fromPageId != null) {
            map.put("fromPageId", fromPageId);
        }
        if (fromFuncId != null) {
            map.put("fromFuncId", fromFuncId);
        }
        return map;
    }

    /**
     * Open info
     */
    public String getUrl() {
        return mUrl;
    }

    public Map<String, Object> getBody() {
        return mBody;
    }

    public SJPageRouteOptions getConfig() {
        return mOptions;
    }

    /**
     * Url head(scheme+host+path)
     */
    public String getUrlHeadPart() {
        if (mUrlHeadPart == null && mUrl != null) {
            mUrlHeadPart = mUrl;
            if (mUrlHeadPart.contains("?")) {
                mUrlHeadPart = mUrlHeadPart.substring(0, mUrlHeadPart.indexOf('?'));
            }
        }
        return mUrlHeadPart == null ? "" : mUrlHeadPart;
    }

    /**
     * Url host+path
     */
    public String getUrlHostPath() {
        if (mUrlHostPath == null && mUrl != null) {
            try {
                Uri uri = Uri.parse(mUrl);
                if (uri != null) {
                    String host = uri.getHost();
                    if (host == null) {
                        host = "";
                    }
                    String path = uri.getPath();
                    if (path == null) {
                        path = "";
                    }
                    if (!host.isEmpty() && !path.isEmpty()) {
                        mUrlHostPath = host + path;
                    }
                }
            } catch (Exception e) {
                SJPageRouteLog.e("Exception of getUrlHostPath", android.util.Log.getStackTraceString(e), TAG, TAG1, "", "");
            }
        }
        return mUrlHostPath;
    }

    /**
     * Url query
     */
    public Map<String, String> getUrlQuery() {
        if (mUrlQuery == null) {
            Map<String, String> urlQuery = new HashMap<>();
            try {
                if (mUrl != null) {
                    Uri uri = Uri.parse(mUrl);
                    Set<String> names = uri.getQueryParameterNames();
                    for (String name : names) {
                        String value = uri.getQueryParameter(name);
                        urlQuery.put(name, value);
                    }
                }
            } catch (Exception e) {
                SJPageRouteLog.e("Exception of getUrlQuery", android.util.Log.getStackTraceString(e), TAG, TAG1, "", "");
            }
            mUrlQuery = urlQuery;
        }
        return mUrlQuery;
    }

    /**
     * All Query (mUrlQuery+body)
     */
    public Map<String, Object> getAllQuery() {
        if (mAllQuery == null) {
            Map<String, Object> allQuery = new HashMap<>(getUrlQuery());
            if (mBody != null) {
                for (Map.Entry<?, ?> entry : mBody.entrySet()) {
                    if (entry.getKey() instanceof String) {
                        allQuery.put((String) entry.getKey(), entry.getValue());
                    }
                }
            }
            mAllQuery = allQuery;
        }
        return mAllQuery;
    }

    public Object getObject(String key) {
        return getAllQuery().get(key);
    }

    public String getString(String key, String value) {
        return SJMapParser.getString(getAllQuery(), key, value);
    }

    public boolean getBool(String key, boolean value) {
        return SJMapParser.getBoolean(getAllQuery(), key, value);
    }

    public int getInt(String key, int value) {
        return SJMapParser.getInt(getAllQuery(), key, value);
    }

    public long getLong(String key, long value) {
        return SJMapParser.getLong(getAllQuery(), key, value);
    }

    public double getFloat(String key, double value) {
        return SJMapParser.getDouble(getAllQuery(), key, value);
    }

    /**
     * 是否是：Flutter
     */
    public boolean isFlutter() {
        String url = getUrlHeadPart();
        return url != null && url.startsWith(SJPageManager.scheme + "://flutter/");
    }

    /**
     * 是否是：Native 页面
     */
    public boolean isNative() {
        String url = getUrlHeadPart();
        return url != null && url.startsWith(SJPageManager.scheme + "://native/");
    }

    /**
     * 是否是：Web
     */
    public boolean isWeb() {
        String url = getUrlHeadPart();
        if (url != null) {
            return url.startsWith("http");
        }
        return false;
    }

}
