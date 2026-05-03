import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_worksmart_mobile_app/shared/model/admin_models/dashboard_model.dart';

const String _usersCollection = 'user_data';
const String _leaveRecordsSubcollection = 'leave_records';

Future<List<LeaveRequest>> _getLeaveRequestsFromCollection() async {
  final List<LeaveRequest> requests = [];
  final usersSnapshot = await FirebaseFirestore.instance
      .collection(_usersCollection)
      .get();

  for (final userDoc in usersSnapshot.docs) {
    final user = userDoc.data();
    final employeeId = userDoc.id;
    final leaveSnapshot = await userDoc.reference
        .collection(_leaveRecordsSubcollection)
        .get();

    for (final doc in leaveSnapshot.docs) {
      final record = doc.data();

      final dynamic statusUpdatedAtRaw =
          record['status_updated_at_utc'] ??
          record['status_updated_at'] ??
          record['updated_at_utc'] ??
          record['updated_at'];
      final dynamic statusUpdatedAtUnixRaw =
          record['status_updated_at_unix'] ??
          record['status_updated_at_ts'] ??
          record['updated_at_unix'] ??
          record['updated_at_ts'];

      final String? statusUpdatedAtUtc = _toUtcIsoString(statusUpdatedAtRaw);
      final int? statusUpdatedAtUnix =
          _toUnixMillis(statusUpdatedAtUnixRaw) ??
          _toUnixMillis(statusUpdatedAtUtc);

      requests.add(
        LeaveRequest(
          id: (record['request_id'] ?? doc.id).toString(),
          employeeId: employeeId,
          employeeName: (user['display_name'] ?? '').toString(),
          profileUrl: (user['profile_url'] ?? '').toString(),
          leaveType: _mapLeaveType((record['type'] ?? '').toString()),
          startDate: _normalizeDateString(record['start_date']),
          endDate: _normalizeDateString(record['end_date']),
          reason: (record['reason'] ?? '').toString(),
          attachmentUrl: record['attachment_url'] as String?,
          status: (record['status'] ?? 'pending').toString().toLowerCase(),
          statusUpdatedAtUtc: statusUpdatedAtUtc,
          statusUpdatedAtUnix: statusUpdatedAtUnix,
        ),
      );
    }
  }

  requests.sort((a, b) {
    final int aKey =
        a.statusUpdatedAtUnix ??
        DateTime.tryParse(a.startDate)?.millisecondsSinceEpoch ??
        0;
    final int bKey =
        b.statusUpdatedAtUnix ??
        DateTime.tryParse(b.startDate)?.millisecondsSinceEpoch ??
        0;
    return bKey.compareTo(aKey);
  });

  return requests;
}

// Map leave type from mock data format to display format
String _mapLeaveType(String type) {
  const typeMap = {
    'annual_leave': 'Annual Leave',
    'sick_leave': 'Sick Leave',
    'personal_leave': 'Personal Leave',
    'maternity_leave': 'Maternity Leave',
  };
  return typeMap[type] ?? type;
}

String _normalizeDateString(dynamic value) {
  final String? maybeIso = _toUtcIsoString(value);
  if (maybeIso == null || maybeIso.isEmpty) {
    return DateTime.now().toUtc().toIso8601String();
  }
  return maybeIso;
}

String? _toUtcIsoString(dynamic value) {
  if (value == null) return null;

  if (value is Timestamp) {
    return value.toDate().toUtc().toIso8601String();
  }

  if (value is DateTime) {
    return value.toUtc().toIso8601String();
  }

  if (value is int) {
    return DateTime.fromMillisecondsSinceEpoch(
      value,
      isUtc: true,
    ).toIso8601String();
  }

  if (value is num) {
    return DateTime.fromMillisecondsSinceEpoch(
      value.toInt(),
      isUtc: true,
    ).toIso8601String();
  }

  final String text = value.toString().trim();
  if (text.isEmpty) return null;

  final DateTime? parsedDate = DateTime.tryParse(text);
  if (parsedDate != null) {
    return parsedDate.toUtc().toIso8601String();
  }

  return text;
}

int? _toUnixMillis(dynamic value) {
  if (value == null) return null;

  if (value is Timestamp) {
    return value.toDate().toUtc().millisecondsSinceEpoch;
  }

  if (value is DateTime) {
    return value.toUtc().millisecondsSinceEpoch;
  }

  if (value is int) {
    return value;
  }

  if (value is num) {
    return value.toInt();
  }

  final String text = value.toString().trim();
  if (text.isEmpty) return null;

  final int? asInt = int.tryParse(text);
  if (asInt != null) {
    return asInt;
  }

  final DateTime? parsedDate = DateTime.tryParse(text);
  if (parsedDate != null) {
    return parsedDate.toUtc().millisecondsSinceEpoch;
  }

  return null;
}

class LeaveRequestsController extends ChangeNotifier {
  List<LeaveRequest> _allRequests = <LeaveRequest>[];
  List<LeaveRequest> _filteredRequests = <LeaveRequest>[];
  String _searchQuery = '';
  String _leaveTypeFilter = 'all';
  String _statusFilter = 'all';
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isLoading = false;

  LeaveRequestsController() {
    _reloadRequestsFromSource();
  }

  List<LeaveRequest> get filteredRequests => _filteredRequests;
  String get searchQuery => _searchQuery;
  String get leaveTypeFilter => _leaveTypeFilter;
  String get statusFilter => _statusFilter;
  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;
  bool get isLoading => _isLoading;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<void> _reloadRequestsFromSource({bool notify = true}) async {
    _allRequests = await _getLeaveRequestsFromCollection();
    _applyFilters();
    if (notify) {
      notifyListeners();
    }
  }

  void filterRequests(String query) {
    _searchQuery = query.toLowerCase();
    _applyFilters();
    notifyListeners();
  }

  void setLeaveTypeFilter(String value) {
    _leaveTypeFilter = value;
    _applyFilters();
    notifyListeners();
  }

  void setStatusFilter(String value) {
    _statusFilter = value;
    _applyFilters();
    notifyListeners();
  }

  Future<void> setDateRange(DateTime? start, DateTime? end) async {
    _setLoading(true);
    _startDate = start;
    _endDate = end;
    _applyFilters();
    await Future.delayed(const Duration(milliseconds: 400));
    _setLoading(false);
  }

  Future<void> clearDateRange() async {
    _setLoading(true);
    _startDate = null;
    _endDate = null;
    _applyFilters();
    await Future.delayed(const Duration(milliseconds: 400));
    _setLoading(false);
  }

  void _applyFilters() {
    _filteredRequests = _allRequests.where((request) {
      // Text search
      bool textMatch =
          _searchQuery.isEmpty ||
          request.employeeName.toLowerCase().contains(_searchQuery) ||
          request.employeeId.toLowerCase().contains(_searchQuery);

      if (!textMatch) return false;

      final normalizedLeaveType = request.leaveType.toLowerCase();
      final leaveTypeMatches =
          _leaveTypeFilter == 'all' ||
          (_leaveTypeFilter == 'sick' &&
              normalizedLeaveType.contains('sick')) ||
          (_leaveTypeFilter == 'annual' &&
              normalizedLeaveType.contains('annual'));

      if (!leaveTypeMatches) return false;

      final statusMatches =
          _statusFilter == 'all' ||
          request.status.toLowerCase() == _statusFilter;

      if (!statusMatches) return false;

      // Date range filter
      if (_startDate != null || _endDate != null) {
        final DateTime? requestStart = DateTime.tryParse(request.startDate);
        final DateTime? requestEnd = DateTime.tryParse(request.endDate);

        if (requestStart == null || requestEnd == null) {
          return false;
        }

        if (_startDate != null && requestEnd.isBefore(_startDate!)) {
          return false;
        }

        if (_endDate != null && requestStart.isAfter(_endDate!)) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  Map<String, int> getRequestStats() {
    return {
      'pending': _allRequests.where((r) => r.status == 'pending').length,
      'approved': _allRequests.where((r) => r.status == 'approved').length,
      'rejected': _allRequests.where((r) => r.status == 'rejected').length,
    };
  }

  Future<bool> updateRequestStatus(String requestId, String newStatus) async {
    final String normalizedStatus = newStatus.trim().toLowerCase();
    if (normalizedStatus != 'pending' &&
        normalizedStatus != 'approved' &&
        normalizedStatus != 'rejected') {
      return false;
    }

    bool didUpdate = false;
    _setLoading(true);

    try {
      final existingRequest = _allRequests.where(
        (request) => request.id == requestId,
      );
      if (existingRequest.isEmpty) {
        return false;
      }

      final employeeId = existingRequest.first.employeeId.trim();
      if (employeeId.isEmpty) {
        return false;
      }

      final query = await FirebaseFirestore.instance
          .collection(_usersCollection)
          .doc(employeeId)
          .collection(_leaveRecordsSubcollection)
          .where('request_id', isEqualTo: requestId)
          .limit(1)
          .get();

      if (query.docs.isEmpty) {
        return false;
      }

      final now = DateTime.now().toUtc();
      await query.docs.first.reference.update({
        'status': normalizedStatus,
        'status_updated_at_utc': now.toIso8601String(),
        'status_updated_at_unix': now.millisecondsSinceEpoch,
        'updated_at_utc': now.toIso8601String(),
        'updated_at_unix': now.millisecondsSinceEpoch,
      });

      await _reloadRequestsFromSource(notify: false);
      didUpdate = true;
    } catch (_) {
      didUpdate = false;
    } finally {
      _setLoading(false);
    }

    return didUpdate;
  }
}
