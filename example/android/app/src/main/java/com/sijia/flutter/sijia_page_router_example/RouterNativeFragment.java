package com.sijia.flutter.sijia_page_router_example;

import android.os.Bundle;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;

import com.sijia.flutter.sijia_page_router_example.router.page.MyNativeFragment;

public final class RouterNativeFragment extends MyNativeFragment {
    private final RouteTestNativePageActions testActions = new RouteTestNativePageActions();

    @Nullable
    @Override
    public View onCreateView(@NonNull LayoutInflater inflater, @Nullable ViewGroup container, @Nullable Bundle state) {
        RouteTestChannel.shared().trackPage(this);
        return testActions.nativeControls(requireActivity(), this);
    }

    @Override
    public void onResume() {
        super.onResume();
        testActions.scheduleNativeReturn(this);
    }
}
