package com.sijia.flutter.sijia_page_router;

import android.os.Handler;
import android.os.Looper;

import com.sijia.flutter.sijia_page_router.utils.SJPageRouteLog;

import androidx.annotation.UiThread;

import java.util.HashMap;
import java.util.Map;
import java.util.function.Consumer;

import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.embedding.engine.FlutterEngineCache;

/**
 * 页面销毁后的引擎释放。Dart Ack 或五秒超时，并且宿主完成解绑后，才移出索引并按需要销毁。
 * 只保存等待确认的引擎，不持有 Activity / Fragment。
 */
final class SJEngineReleaseAck {
    private static final String TAG = "PageRouter";
    private static final String TAG1 = "EngineReleaseAck";

    /**
     * 只处理挂在这台插件上的引擎。
     */
    private final SJPageRoutePlugin plugin;
    /**
     * 超时和释放都投递到主线程。
     */
    private final Handler mainHandler = new Handler(Looper.getMainLooper());
    /**
     * 按页面 ID 保存尚未释放的一轮销毁。同一 ID 同时只有一轮。
     */
    private final Map<String, PendingDestroy> pendingDestroy = new HashMap<>();

    /**
     * 每页独立引擎的一轮销毁。
     */
    private static final class PendingDestroy {
        /**
         * 这一轮销毁对应的页面 ID。
         */
        final String pageId;
        /**
         * 等待释放的引擎。强引用保证确认前引擎不会被回收。
         */
        final FlutterEngine engine;
        /**
         * FlutterEngineCache 中的缓存 ID。为空表示不是缓存引擎。
         */
        final String engineCacheId;
        /**
         * 确认并解绑后是否调用 engine.destroy。缓存引擎通常保留。
         */
        final boolean destroyEngine;
        /**
         * Dart 已 Ack，或五秒超时已代替确认。
         */
        boolean confirmed;
        /**
         * 宿主已完成 SDK 的 onDestroy / onDetach。
         */
        boolean hostDetached;
        /**
         * SDK 已开始销毁引擎，不再由本流程调用 destroy。
         */
        boolean engineDestroying;
        /**
         * 区分单独移除插件与正在销毁引擎；结束等待时移除。
         */
        FlutterEngine.EngineLifecycleListener destroyListener;
        /**
         * 五秒兜底。释放或取消等待时移除。
         */
        Runnable timeout;

        PendingDestroy(String pageId, FlutterEngine engine, String engineCacheId, boolean destroyEngine) {
            this.pageId = pageId;
            this.engine = engine;
            this.engineCacheId = engineCacheId;
            this.destroyEngine = destroyEngine;
        }
    }

    SJEngineReleaseAck(SJPageRoutePlugin plugin) {
        this.plugin = plugin;
    }

    /**
     * 登记当前页面的独立引擎；同 ID 重建时旧引擎仍可等待自己的销毁确认。
     */
    @UiThread
    void onHostAttached(String pageId, FlutterEngine engine) {
        if (!owns(pageId, engine)) {
            return;
        }
        // A recreated shared host may reuse its ID before the old acknowledgement arrives.
        PendingDestroy pending = pendingDestroy.get(pageId);
        if (pending != null && pending.engine == engine) {
            removePending(pending);
        }
        SJPageManager.addEngine(pageId, engine);
    }

    /**
     * 开始等待销毁确认。
     * 新的一轮在登记超时后调用 {@code notifyDart}。同一引擎重复进入时不再通知。
     *
     * @return 是否由本流程接管这台引擎，宿主据此暂缓 SDK 销毁。
     */
    @UiThread
    boolean onDestroy(String pageId, FlutterEngine engine, String engineCacheId, boolean destroyEngine,
                      Runnable notifyDart) {
        if (!owns(pageId, engine)) {
            return false;
        }
        PendingDestroy previous = pendingDestroy.get(pageId);
        if (previous != null) {
            return previous.engine == engine;
        }
        PendingDestroy pending = new PendingDestroy(pageId, engine, engineCacheId,
                destroyEngine && !SJFlutterEngineManager.shared().isSharedEngine(engine));
        pendingDestroy.put(pageId, pending);
        pending.destroyListener = new FlutterEngine.EngineLifecycleListener() {
            @Override
            public void onPreEngineRestart() {
            }

            @Override
            public void onEngineWillDestroy() {
                pending.engineDestroying = true;
                // SDK 此时正在遍历生命周期监听，下一轮再移除自身，避免修改它的集合。
                mainHandler.post(() -> {
                    if (pendingDestroy.get(pageId) == pending) {
                        forgetDestroyedEngine(pending);
                    }
                });
            }
        };
        engine.addEngineLifecycleListener(pending.destroyListener);
        pending.timeout = () -> {
            if (pendingDestroy.get(pageId) == pending && !pending.engineDestroying) {
                SJPageRouteLog.i("onDestroy acknowledgement timed out: " + pageId, "", TAG, TAG1, "", "");
                pending.confirmed = true;
                scheduleRelease(pending);
            }
        };
        mainHandler.postDelayed(pending.timeout, 5000);
        notifyDart.run();
        return true;
    }

    /**
     * 必须由宿主在 SDK super.onDestroy / onDetach 完成后调用。
     */
    @UiThread
    void onHostDetached(String pageId, FlutterEngine engine) {
        PendingDestroy pending = pendingDestroy.get(pageId);
        if (pending != null && pending.engine == engine) {
            pending.hostDetached = true;
            if (pending.confirmed) {
                scheduleRelease(pending);
            }
        } else {
            // 普通 SDK detach / engine eviction 没有等待中的销毁，Manager 不再保活。
            SJPageManager.removeEngine(pageId, engine);
        }
    }

    /**
     * 先回调确认结果，再安排释放。销毁要等当前消息处理及宿主解绑结束。
     */
    @UiThread
    void acknowledge(String pageId, Consumer<Boolean> reply) {
        PendingDestroy pending = pageId == null ? null : pendingDestroy.get(pageId);
        boolean accepted = pending != null && !pending.confirmed && ownsEngine(pending.engine);
        reply.accept(accepted);
        if (accepted) {
            pending.confirmed = true;
            scheduleRelease(pending);
        }
    }

    /**
     * 这里只清索引；引擎销毁监听会在 SDK 遍历结束后的主线程消息中清理等待。
     */
    @UiThread
    void onPluginDetached() {
        SJPageManager.removeEngines(plugin);
    }

    /**
     * 确认和解绑都完成后，放到下一轮主线程消息里释放，避免打断当前的 Ack 回复。
     */
    private void scheduleRelease(PendingDestroy pending) {
        mainHandler.post(() -> {
            if (pendingDestroy.get(pending.pageId) != pending) {
                return;
            }
            if (pending.engineDestroying) {
                forgetDestroyedEngine(pending);
                return;
            }
            if (!pending.confirmed || !pending.hostDetached) {
                return;
            }
            // 先清 pending，避免 engine.destroy 回调重入；旧 ID 索引被替换也必须释放捕获的旧引擎。
            removePending(pending);
            SJPageManager.removeEngine(pending.pageId, pending.engine);
            if (pending.destroyEngine) {
                removeCachedEngine(pending);
                pending.engine.destroy();
            }
        });
    }

    /**
     * SDK 已负责销毁，只清理等待和指向这台引擎的索引，不再次调用 destroy。
     */
    private void forgetDestroyedEngine(PendingDestroy pending) {
        removePending(pending);
        SJPageManager.removeEngine(pending.pageId, pending.engine);
        removeCachedEngine(pending);
    }

    /**
     * 缓存可能已换成新引擎，仅移除仍指向本轮引擎的记录。
     */
    private void removeCachedEngine(PendingDestroy pending) {
        if (pending.engineCacheId != null
                && FlutterEngineCache.getInstance().get(pending.engineCacheId) == pending.engine) {
            FlutterEngineCache.getInstance().remove(pending.engineCacheId);
        }
    }

    /**
     * 移出等待表并取消超时。这里不销毁引擎。
     */
    private void removePending(PendingDestroy pending) {
        if (pendingDestroy.get(pending.pageId) == pending) {
            pendingDestroy.remove(pending.pageId);
        }
        if (pending.timeout != null) {
            mainHandler.removeCallbacks(pending.timeout);
            pending.timeout = null;
        }
        if (pending.destroyListener != null) {
            pending.engine.removeEngineLifecycleListener(pending.destroyListener);
            pending.destroyListener = null;
        }
    }

    /**
     * 页面 ID 有效，且引擎上的 SJPageRoutePlugin 就是当前插件。
     */
    private boolean owns(String pageId, FlutterEngine engine) {
        return pageId != null && !pageId.isEmpty() && ownsEngine(engine);
    }

    /**
     * 引擎上注册的 SJPageRoutePlugin 是当前实例。
     */
    private boolean ownsEngine(FlutterEngine engine) {
        return engine != null && engine.getPlugins().get(SJPageRoutePlugin.class) == plugin;
    }
}
