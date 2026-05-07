import 'package:flutter/material.dart';
import 'package:flutter_worksmart_mobile_app/features/admin/auth/presentation/auth_page/auth_admin_screen.dart';
import 'package:flutter_worksmart_mobile_app/features/admin/dashboard/presentation/analytics__screen.dart';
import 'package:flutter_worksmart_mobile_app/features/admin/dashboard/presentation/attendent_record_screen.dart';
import 'package:flutter_worksmart_mobile_app/features/admin/dashboard/presentation/geofencing_screen.dart';
import 'package:flutter_worksmart_mobile_app/features/admin/dashboard/presentation/holiday_management_screen.dart';
import 'package:flutter_worksmart_mobile_app/features/admin/dashboard/presentation/homepage_dashboard_screen.dart';
import 'package:flutter_worksmart_mobile_app/features/admin/dashboard/presentation/manage_users_screen.dart';
import 'package:flutter_worksmart_mobile_app/features/admin/dashboard/presentation/mange_leaveemp_dashboard_screen.dart';
import 'package:flutter_worksmart_mobile_app/features/admin/dashboard/presentation/system_settings_screen.dart';

class AppAdminRoute {
  static const String authAdminScreen = '/admin-auth';
  static const String adminDashboard = '/admin-dashboard';
  static const String staffManagement = '/admin-staff-management';
  static const String geofencing = '/admin-geofencing';
  static const String holidays = '/admin-holidays';
  static const String leaveRequests = '/admin-leave-requests';
  static const String analyticsReports = '/admin-analytics-reports';
  static const String attendentRecord = '/admin-attendent-record';
  static const String systemSettings = '/admin-system-settings';

  // ──────────────── ADMIN ROUTE DEFINITIONS ────────────────
  static Map<String, WidgetBuilder> routes = {
    authAdminScreen: (context) => const AuthAdminScreen(),
    adminDashboard: (context) => const AdminDashboardScreen(),
    staffManagement: (context) => const ManageUsersScreen(),
    geofencing: (context) => const GeofencingScreen(),
    holidays: (context) => const HolidayManagementScreen(),
    leaveRequests: (context) => const MangeLeaveEmpDashboardScreen(),
    analyticsReports: (context) => const AnalyticsScreen(),
    attendentRecord: (context) => const AttendentRecordScreen(),
    systemSettings: (context) => const AdminSystemSettingsScreen(),
  };
}
