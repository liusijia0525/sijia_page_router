package com.sijia.flutter.sijia_page_router_example.router

import com.sijia.flutter.sijia_page_router.page_route.SJPageRouteRequest

interface IRouteInterceptor {
    fun intercept(request: SJPageRouteRequest): Boolean
}
