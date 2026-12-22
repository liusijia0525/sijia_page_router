package com.sijia.flutter.sijia_page_router_example.router.page

import android.app.Activity
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.view.Gravity
import android.widget.FrameLayout
import android.widget.TextView
import androidx.core.view.ViewCompat
import androidx.core.view.WindowInsetsCompat

/** A native overlay that stays visible when an Activity replaces its content view. */
internal object PageTypeBadge {
    fun install(activity: Activity, type: String) {
        val decor = activity.window.decorView as FrameLayout
        val density = activity.resources.displayMetrics.density
        fun dp(value: Int) = (value * density).toInt()

        val badge = TextView(activity).apply {
            text = type
            contentDescription = "页面类型：$type"
            textSize = 14f
            setTypeface(null, Typeface.BOLD)
            setTextColor(Color.WHITE)
            setPadding(dp(10), dp(5), dp(10), dp(5))
            background = GradientDrawable().apply {
                setColor(Color.parseColor(if (type == "Flutter") "#2457A6" else "#9A4610"))
                cornerRadius = dp(8).toFloat()
            }
            elevation = dp(8).toFloat()
            isClickable = false
            isFocusable = false
        }
        val layout = FrameLayout.LayoutParams(
            FrameLayout.LayoutParams.WRAP_CONTENT,
            FrameLayout.LayoutParams.WRAP_CONTENT,
            Gravity.TOP or Gravity.END,
        ).apply {
            topMargin = dp(12)
            rightMargin = dp(12)
            leftMargin = dp(12)
        }
        decor.addView(badge, layout)
        ViewCompat.setOnApplyWindowInsetsListener(badge) { _, insets ->
            val safeArea = insets.getInsets(
                WindowInsetsCompat.Type.systemBars() or WindowInsetsCompat.Type.displayCutout(),
            )
            layout.topMargin = safeArea.top + dp(12)
            layout.rightMargin = safeArea.right + dp(12)
            layout.leftMargin = safeArea.left + dp(12)
            badge.layoutParams = layout
            insets
        }
        ViewCompat.requestApplyInsets(badge)
    }
}
