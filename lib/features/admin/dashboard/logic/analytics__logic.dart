import 'package:flutter/material.dart';
import 'package:flutter_worksmart_mobile_app/core/util/database/realtime_data_controller.dart';
import 'package:flutter_worksmart_mobile_app/shared/model/user_model/user_profile.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';

class AnalyticsController extends ChangeNotifier {
  late List<UserProfile> _allEmployees = [];
  late List<Map<String, dynamic>> _attendanceRecords = [];
  late List<Map<String, dynamic>> _leaveRecordsData = [];
  final RealtimeDataController _realtime;
  final FirebaseFirestore _firestore;
  StreamSubscription<List<Map<String, dynamic>>>? _usersSub;
  StreamSubscription<List<Map<String, dynamic>>>? _attendanceSub;
  StreamSubscription<List<Map<String, dynamic>>>? _leaveRecordsSub;
  String _selectedMetric = 'attendance';
  String _selectedPeriod = 'month';
  String _selectedDepartment = 'all';
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;
  bool _isLoading = false;

  static const String _usersCollection = 'user_data';
  static const String _leaveRecordsSubcollection = 'leave_records';

  AnalyticsController({
    RealtimeDataController? realtime,
    FirebaseFirestore? firestore,
  })  : _realtime = realtime ?? RealtimeDataController(),
        _firestore = firestore ?? FirebaseFirestore.instance {
    // Start listening to Firestore-backed user records and map to models.
    _usersSub = _realtime.watchUserRecords().listen((records) {
      _allEmployees = records.map((json) => UserProfile.fromJson(json)).toList();
      notifyListeners();
      _startLeaveRecordsListener();
    });
    // Start listening to real attendance records from Firestore.
    _attendanceSub = _realtime.watchAttendanceRecords().listen((records) {
      _attendanceRecords = records;
      notifyListeners();
    });
  }

  void _startLeaveRecordsListener() {
    _leaveRecordsSub?.cancel();
    _leaveRecordsSub = _watchLeaveRecords().listen((records) {
      _leaveRecordsData = records;
      notifyListeners();
    });
  }

  Stream<List<Map<String, dynamic>>> _watchLeaveRecords() async* {
    // Listen to all leave_records subcollections from all users
    while (true) {
      try {
        final allLeaves = <Map<String, dynamic>>[];
        final usersSnapshot = await _firestore.collection(_usersCollection).get();

        for (final userDoc in usersSnapshot.docs) {
          final userId = userDoc.id;
          final leaveSnapshot = await userDoc.reference
              .collection(_leaveRecordsSubcollection)
              .get();

          for (final doc in leaveSnapshot.docs) {
            final record = Map<String, dynamic>.from(doc.data());
            record['employee_id'] = userId;
            allLeaves.add(record);
          }
        }

        yield allLeaves;
        await Future.delayed(const Duration(seconds: 5)); // Poll every 5 seconds
      } catch (_) {
        yield [];
        await Future.delayed(const Duration(seconds: 5));
      }
    }
  }

  @override
  void dispose() {
    _usersSub?.cancel();
    _attendanceSub?.cancel();
    _leaveRecordsSub?.cancel();
    super.dispose();
  }

  String get selectedMetric => _selectedMetric;
  String get selectedPeriod => _selectedPeriod;
  String get selectedDepartment => _selectedDepartment;
  int get selectedMonth => _selectedMonth;
  int get selectedYear => _selectedYear;
  bool get isLoading => _isLoading;

  Future<void> changeMetric(String metric) async {
    _setLoading(true);
    _selectedMetric = metric;
    await Future.delayed(const Duration(milliseconds: 600));
    _setLoading(false);
  }

  Future<void> changePeriod(String period) async {
    _setLoading(true);
    _selectedPeriod = period;
    await Future.delayed(const Duration(milliseconds: 600));
    _setLoading(false);
  }

  Future<void> changeMonth(int month) async {
    _setLoading(true);
    _selectedMonth = month;
    await Future.delayed(const Duration(milliseconds: 450));
    _setLoading(false);
  }

  Future<void> changeYear(int year) async {
    _setLoading(true);
    _selectedYear = year;
    await Future.delayed(const Duration(milliseconds: 450));
    _setLoading(false);
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void changeDepartment(String dept) {
    _selectedDepartment = dept;
    notifyListeners();
  }

  List<String> getAllDepartments() {
    final departments = <String>{'all'}; // Add 'all' option explicitly
    for (var user in _allEmployees) {
      departments.add(user.departmentId);
    }
    return departments.toList();
  }

  // Helper to get employees filtered by department
  List<UserProfile> get _filteredEmployees {
    if (_selectedDepartment == 'all') return _allEmployees;
    return _allEmployees
        .where((e) => e.departmentId == _selectedDepartment)
        .toList();
  }

  // Helper to get date range based on selected period, month, and year
  (DateTime, DateTime) _getDateRange() {
    final year = _selectedYear;
    final month = _selectedMonth;

    switch (_selectedPeriod) {
      case 'week':
        // Current week: last 7 days from today
        final now = DateTime.now();
        return (now.subtract(const Duration(days: 7)), now);

      case 'month':
        // Selected month
        final start = DateTime(year, month, 1);
        final end = DateTime(year, month + 1, 0); // Last day of month
        return (start, end);

      case 'quarter':
        // Quarter containing selected month
        int quarterStart = ((month - 1) ~/ 3) * 3 + 1;
        int quarterEnd = quarterStart + 2;
        final start = DateTime(year, quarterStart, 1);
        final end = DateTime(year, quarterEnd + 1, 0);
        return (start, end);

      case 'year':
        // Full year
        return (DateTime(year, 1, 1), DateTime(year, 12, 31));

      default:
        // All time: from 2020 to now
        return (DateTime(2020, 1, 1), DateTime.now());
    }
  }

  // Helper to parse date string in 'YYYY-MM-DD' format or Timestamp
  DateTime? _parseDateString(dynamic value) {
    if (value == null) return null;

    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }

    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt());
    }

    final dateStr = value.toString().trim();
    if (dateStr.isEmpty) return null;

    try {
      return DateTime.parse(dateStr);
    } catch (_) {
      return null;
    }
  }

  // --- Metrics Getters (Real Data Only) ---

  Map<String, dynamic> getAttendanceMetrics() {
    final employees = _filteredEmployees;
    if (employees.isEmpty) {
      return {
        'presentDays': 0,
        'absentDays': 0,
        'lateDays': 0,
        'presentRate': 0.0,
        'totalEmployees': 0,
      };
    }

    final (rangeStart, rangeEnd) = _getDateRange();

    // Calculate from real Firestore attendance records within date range
    int presentCount = 0;
    int lateCount = 0;
    
    for (final record in _attendanceRecords) {
      final uid = record['uid']?.toString() ?? '';
      // Only count records for filtered employees
      if (!employees.any((e) => e.uid == uid)) continue;

      final dateStr = record['date']?.toString() ?? '';
      final recordDate = _parseDateString(dateStr);
      
      // Only count records within selected date range
      if (recordDate == null || 
          recordDate.isBefore(rangeStart) || 
          recordDate.isAfter(rangeEnd)) continue;

      final status = record['status']?.toString() ?? '';
      if (status == 'on_time') {
        presentCount++;
      } else if (status == 'late') {
        lateCount++;
      }
    }
    
    // Absent = employees with no attendance record in current period
    final absentCount = employees.length - presentCount - lateCount;

    final total = presentCount + lateCount + absentCount;

    return {
      'presentDays': presentCount,
      'absentDays': absentCount,
      'lateDays': lateCount,
      'presentRate': total > 0 ? (presentCount / total) * 100 : 0.0,
      'totalEmployees': employees.length,
    };
  }

  Map<String, dynamic> getLeaveMetrics() {
    final employees = _filteredEmployees;
    if (employees.isEmpty) {
      return {
        'totalRequests': 0,
        'approved': 0,
        'pending': 0,
        'rejected': 0,
        'approvalRate': 0.0,
        'totalEmployees': 0,
      };
    }

    final (rangeStart, rangeEnd) = _getDateRange();

    // Calculate from real leave records subcollection within date range
    int totalRequests = 0;
    int approvedCount = 0;
    int pendingCount = 0;
    int rejectedCount = 0;

    final employeeIds = {for (var e in employees) e.uid};

    for (final leaveRecord in _leaveRecordsData) {
      final employeeId = leaveRecord['employee_id']?.toString() ?? '';
      
      // Only count leaves for filtered employees
      if (!employeeIds.contains(employeeId)) continue;

      final startDateStr = leaveRecord['start_date']?.toString() ?? '';
      final endDateStr = leaveRecord['end_date']?.toString() ?? '';
      
      final startDate = _parseDateString(startDateStr);
      final endDate = _parseDateString(endDateStr);

      // Skip if dates invalid or don't overlap with range
      if (startDate == null || endDate == null) continue;
      if (endDate.isBefore(rangeStart) || startDate.isAfter(rangeEnd)) continue;

      totalRequests++;
      final status = leaveRecord['status']?.toString() ?? 'pending';
      if (status.toLowerCase() == 'approved') {
        approvedCount++;
      } else if (status.toLowerCase() == 'pending') {
        pendingCount++;
      } else if (status.toLowerCase() == 'rejected') {
        rejectedCount++;
      }
    }

    return {
      'totalRequests': totalRequests,
      'approved': approvedCount,
      'pending': pendingCount,
      'rejected': rejectedCount,
      'approvalRate': totalRequests > 0 ? (approvedCount / totalRequests) * 100 : 0.0,
      'totalEmployees': employees.length,
    };
  }

  // --- Chart Data Builder ---

  List<ChartDataPoint> getChartData() {
    final metrics = getMetricData();
    // Helper to safe cast
    int val(String key) => (metrics[key] as num? ?? 0).toInt();

    switch (_selectedMetric) {
      case 'attendance':
        return [
          ChartDataPoint('Present', val('presentDays'), Colors.greenAccent),
          ChartDataPoint('Absent', val('absentDays'), Colors.redAccent),
          ChartDataPoint('Late', val('lateDays'), Colors.orangeAccent),
        ];
      case 'leaves':
        return [
          ChartDataPoint('Approved', val('approved'), Colors.tealAccent),
          ChartDataPoint('Pending', val('pending'), Colors.amberAccent),
          ChartDataPoint('Rejected', val('rejected'), Colors.redAccent),
        ];
      default:
        return [];
    }
  }

  Map<String, dynamic> getMetricData() {
    switch (_selectedMetric) {
      case 'leaves':
        return getLeaveMetrics();
      default:
        return getAttendanceMetrics();
    }
  }

  String getPeriodLabel() {
    switch (_selectedPeriod) {
      case 'week':
        return 'This Week';
      case 'month':
        return 'This Month';
      case 'quarter':
        return 'This Quarter';
      case 'year':
        return 'This Year';
      default:
        return 'All Time';
    }
  }
}

class ChartDataPoint {
  final String label;
  final int value;
  final Color color;
  ChartDataPoint(this.label, this.value, this.color);
}
