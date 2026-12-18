package com.sijia.flutter.sijia_page_router.page;

import static org.junit.Assert.*;

import java.util.List;

import org.junit.Test;

public class SJFlutterNavigatorTest {
    @Test public void duplicateNamesAreRemovedAndReplacedByRouteIdentity() {
        SJFlutterNavigator routes = new SJFlutterNavigator();
        routes.push("first", "/duplicate");
        routes.push("middle", "/middle");
        routes.push("last", "/duplicate");
        routes.remove("first", "/duplicate");
        assertFalse(routes.containsFlutterPage("first"));
        assertTrue(routes.containsFlutterPage("last"));
        routes.replace("replacement", "/new", "middle", "/middle");
        assertEquals(List.of("/new", "/duplicate"), routes.getFlutterRouteList());
        routes.pop("missing", "/duplicate");
        routes.pop("replacement", "/new");
        assertEquals(2, routes.getFlutterRouteList().size());
        routes.pop("last", "/duplicate");
        assertEquals(List.of("/new"), routes.getFlutterRouteList());
    }

    @Test public void removeUsesPreviousRouteWhenIdAndNameAreRepeated() {
        SJFlutterNavigator routes = new SJFlutterNavigator();
        routes.push("first", "/first");
        routes.push("", "/duplicate");
        routes.push("middle", "/middle");
        routes.push("", "/duplicate");
        routes.remove("", "/duplicate", "first", "/first");
        assertEquals(List.of("/first", "/middle", "/duplicate"), routes.getFlutterRouteList());
    }

    @Test public void routeMembershipAndSnapshotsRemainLocalToEachHost() {
        SJFlutterNavigator a = new SJFlutterNavigator(), b = new SJFlutterNavigator();
        a.push("route-a", "/same");
        b.push("route-b", "/same");
        List<String> snapshot = a.getFlutterRouteList();
        a.push("nested-a", "/nested");
        assertEquals(List.of("/same"), snapshot);
        assertFalse(a.containsFlutterPage("route-b"));
        assertFalse(b.containsFlutterPage("nested-a"));
        assertFalse(a.containsFlutterPage(null));
        assertFalse(a.containsFlutterPage(""));
    }
}
