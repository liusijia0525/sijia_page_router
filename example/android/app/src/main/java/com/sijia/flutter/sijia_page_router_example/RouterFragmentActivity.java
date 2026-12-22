package com.sijia.flutter.sijia_page_router_example;

import android.os.Bundle;

import androidx.fragment.app.Fragment;

import com.sijia.flutter.sijia_page_router_example.router.page.MyFlutterFragmentActivity;

import io.flutter.embedding.android.FlutterFragment;
import io.flutter.embedding.android.RenderMode;

/** Exercises SDK restoration of its tagged FlutterFragment through the real base. */
public class RouterFragmentActivity extends MyFlutterFragmentActivity {
    static final String INITIAL_FRAGMENT_STATE = "router_test.initial_fragment_state";

    @Override
    protected void onCreate(Bundle savedState) {
        RouteTestChannel.shared().watchFragments(this);
        super.onCreate(savedState);
        RouteTestChannel.shared().trackPage(this);
    }

    @Override
    protected FlutterFragment createFlutterFragment() {
        getIntent().setExtrasClassLoader(RouterFlutterFragment.class.getClassLoader());
        Fragment.SavedState initialState = getIntent().getParcelableExtra(INITIAL_FRAGMENT_STATE);
        if (initialState == null) {
            return super.createFlutterFragment();
        }
        // Deliberately supply no page ID/request through arguments or the Activity Intent.
        // Production setInitialSavedState must restore both before provideFlutterEngine.
        RouterFlutterFragment fragment = new FlutterFragment.NewEngineFragmentBuilder(RouterFlutterFragment.class)
                .initialRoute("/").renderMode(RenderMode.texture).build();
        fragment.setInitialSavedState(initialState);
        mFlutterFragment = fragment;
        return fragment;
    }
}
