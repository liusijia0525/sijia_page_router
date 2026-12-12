package com.sijia.flutter.sijia_page_router.page;

import android.os.Bundle;
import android.os.Parcel;

import androidx.fragment.app.Fragment;

import com.sijia.flutter.sijia_page_router.page_route.SJPageRouteRequest;

import java.util.UUID;

/**
 * 每个页面实例各自持有的可保存状态，统一管理页面 ID 和路由请求。
 * Activity / Fragment 重建时通过 savedInstanceState、arguments 恢复原页面数据。
 * 宿主负责决定恢复和保存的时机；本类仅在读写时使用 Bundle，不保留宿主或引擎引用。
 */
final class SJSavedPageState {
    // 保存格式沿用原键名，使已有的页面状态仍可恢复。
    private static final String PAGE_ID = "sijia_page_router.page_id";
    private static final String REQUEST = "sijia_page_router.request";

    // AndroidX Fragment 1.7.1 的 FragmentStateManager.saveState() 包装格式。
    // Fragment.SavedState 的公开 Parcelable 实现只写入一个 Bundle。
    // 旧版（如 1.3.6）直接保存用户 Bundle，restoreInitialState 也兼容该格式。
    private static final String FRAGMENT_SAVED_INSTANCE_STATE = "savedInstanceState";
    private static final String FRAGMENT_ARGUMENTS = "arguments";

    /**
     * 逻辑页面的稳定标识，重建时恢复；尚未设置或恢复时为 null。
     */
    private String pageId;
    /**
     * 完整路由请求，包含 URL、参数、来源页面及回调标识。
     */
    private SJPageRouteRequest request;

    /**
     * 仅补齐缺失字段，优先级为：当前值 > savedInstanceState > Fragment arguments。
     * 保留当前值，避免 onCreate 的恢复覆盖 onAttach 中已用于启动引擎的页面 ID。
     * FlutterFragment 需要在 super.onAttach 启动引擎之前调用。
     */
    void restore(Bundle savedState, Bundle arguments) {
        prepare(savedState);
        prepare(arguments);
        if (pageId != null && request != null) {
            return;
        }
        if (pageId == null) {
            pageId = readPageId(savedState);
            if (pageId == null) {
                pageId = readPageId(arguments);
            }
        }
        if (request == null) {
            request = readRequest(savedState);
            if (request == null) {
                request = readRequest(arguments);
            }
        }
    }

    /**
     * setInitialSavedState 是一次显式恢复，覆盖工厂为新实例预设的值。
     * AndroidX 到 onCreate 才交付用户 savedInstanceState；从公开 Parcelable
     * 读取自己的数据，才能在 Flutter 的 super.onAttach 启动引擎前恢复。
     * 不写回 arguments，使 setInitialSavedState(null) 仍能回退原 builder 数据；
     * 此后调用的 setter 则通过各自的 argument 更新继续优先。
     */
    void restoreInitialState(Fragment.SavedState state, Bundle arguments) {
        pageId = null;
        request = null;
        if (state != null) {
            Parcel parcel = Parcel.obtain();
            try {
                state.writeToParcel(parcel, 0);
                parcel.setDataPosition(0);
                Bundle fragmentState = parcel.readBundle(SJPageRouteRequest.class.getClassLoader());
                if (fragmentState != null) {
                    prepare(fragmentState);
                    Bundle savedState = fragmentState.getBundle(FRAGMENT_SAVED_INSTANCE_STATE);
                    restore(savedState == null ? fragmentState : savedState,
                            fragmentState.getBundle(FRAGMENT_ARGUMENTS));
                }
            } finally {
                parcel.recycle();
            }
        }
        restore(null, arguments);
    }

    /**
     * 获取页面 ID；缺失时生成一次 UUID，后续调用返回同一个值。
     */
    String pageId() {
        return pageId(null);
    }

    /**
     * 当前 ID 缺失时先采用宿主提供的启动 ID，再考虑生成 UUID。
     */
    String pageId(String fallback) {
        if (pageId == null) {
            pageId = nonempty(fallback);
            if (pageId == null) {
                pageId = UUID.randomUUID().toString();
            }
        }
        return pageId;
    }

    /**
     * 空串统一视为缺失值，由后续恢复或首次读取确定页面 ID。
     */
    void setPageId(String pageId) {
        this.pageId = nonempty(pageId);
    }

    SJPageRouteRequest request() {
        return request;
    }

    void setRequest(SJPageRouteRequest request) {
        this.request = request;
    }

    /**
     * 将已有值写入 Bundle，供 onSaveInstanceState 或 arguments 使用。
     * 此处不生成 ID，避免只设置 request 时，提前生成的 UUID 抢占 Flutter 的启动 ID。
     */
    void save(Bundle state) {
        if (state != null) {
            state.putString(PAGE_ID, pageId);
            state.putParcelable(REQUEST, request);
        }
    }

    /**
     * 将 setter 的更新写回 Fragment arguments，让系统重建时能在 onAttach 前提供数据。
     * arguments 不存在时，仅在 Fragment 允许修改状态期间创建。
     */
    void saveArguments(Fragment fragment) {
        save(arguments(fragment));
    }

    // setter 只保存修改的字段，避免把尚未提交的 initial saved state 的另一字段
    // 写入 builder arguments，导致之后清空 initial saved state 时无法回退。
    void savePageIdArgument(Fragment fragment) {
        Bundle arguments = arguments(fragment);
        if (arguments != null) {
            arguments.putString(PAGE_ID, pageId);
        }
    }

    void saveRequestArgument(Fragment fragment) {
        Bundle arguments = arguments(fragment);
        if (arguments != null) {
            arguments.putParcelable(REQUEST, request);
        }
    }

    private static Bundle arguments(Fragment fragment) {
        Bundle arguments = fragment.getArguments();
        if (arguments == null && !fragment.isStateSaved()) {
            arguments = new Bundle();
            fragment.setArguments(arguments);
        }
        return arguments;
    }

    private static void prepare(Bundle state) {
        if (state != null) {
            // getString 也可能触发整个 Bundle 解包，必须在首次读取前设置。
            state.setClassLoader(SJPageRouteRequest.class.getClassLoader());
        }
    }

    private static String readPageId(Bundle state) {
        if (state == null) return null;
        String pageId = nonempty(state.getString(PAGE_ID));
        return pageId != null ? pageId : nonempty(state.getString("sijia_page_router.unique_id"));
    }

    private static SJPageRouteRequest readRequest(Bundle state) {
        return state == null ? null : state.getParcelable(REQUEST);
    }

    private static String nonempty(String value) {
        return value == null || value.isEmpty() ? null : value;
    }
}
