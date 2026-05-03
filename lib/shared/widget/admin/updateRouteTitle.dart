import 'package:flutter/material.dart';
import 'package:flutter_worksmart_mobile_app/app/routes/app_admin_route.dart';
import 'package:flutter_worksmart_mobile_app/shared/widget/admin/update_route_title_impl_stub.dart'
    if (dart.library.html) 'package:flutter_worksmart_mobile_app/shared/widget/admin/update_route_title_impl_web.dart';

class UpdateRouteTitle {
  static void _updateWebTitle(String title) => updateDocumentTitle(title);

  static void updateRouteTitle(Route<dynamic> route) {
    final settings = route.settings;
    String title = 'WorkSmart';

    // Admin routes
    if (settings.name == AppAdminRoute.adminDashboard) {
      title = 'Homepage | WorkSmart';
    } else if (settings.name == AppAdminRoute.authAdminScreen) {
      title = 'Admin Login | WorkSmart';
    } else if (settings.name == AppAdminRoute.staffManagement) {
      title = 'Staff Management | WorkSmart';
    } else if (settings.name == AppAdminRoute.geofencing) {
      title = 'Geofencing | WorkSmart';
    } else if (settings.name == AppAdminRoute.leaveRequests) {
      title = 'Leave Requests | WorkSmart';
    } else if (settings.name == AppAdminRoute.analyticsReports) {
      title = 'Analytics Reports | WorkSmart';
    } else if (settings.name == AppAdminRoute.systemSettings) {
      title = 'System Settings | WorkSmart';
    }

    _updateWebTitle(title);
  }
}

class PageTitleObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    UpdateRouteTitle.updateRouteTitle(route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute != null) {
      UpdateRouteTitle.updateRouteTitle(newRoute);
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) {
      UpdateRouteTitle.updateRouteTitle(previousRoute);
    }
  }
}
