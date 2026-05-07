import 'package:flutter/material.dart';
import 'package:flutter_worksmart_mobile_app/app/routes/app_admin_route.dart';
import 'package:flutter_worksmart_mobile_app/config/language_manager.dart';
import 'package:flutter_worksmart_mobile_app/config/theme_manager.dart';
import 'package:flutter_worksmart_mobile_app/core/constants/app_strings.dart';
import 'package:flutter_worksmart_mobile_app/features/admin/dashboard/logic/geofencing_logic.dart';
import 'package:flutter_worksmart_mobile_app/shared/model/office_model/holiday.dart';
import 'package:flutter_worksmart_mobile_app/shared/widget/admin/admin_header_bar.dart';
import 'package:flutter_worksmart_mobile_app/shared/widget/admin/admin_side_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HolidayManagementScreen extends StatefulWidget {
  const HolidayManagementScreen({super.key});

  @override
  State<HolidayManagementScreen> createState() =>
      _HolidayManagementScreenState();
}

class _HolidayManagementScreenState extends State<HolidayManagementScreen> {
  late final GeofencingController _controller;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  String? _selectedOfficeId;
  DateTime _visibleMonth = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    1,
  );
  DateTime? _selectedDay;
  final ScrollController _rightScrollController = ScrollController();
  final Map<String, GlobalKey> _holidayKeys = {};

  @override
  void initState() {
    super.initState();
    _controller = GeofencingController();
    _loadSavedOfficeSelection();
  }

  Future<void> _loadSavedOfficeSelection() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('selected_office_id');
      if (saved != null && saved.isNotEmpty) {
        if (!mounted) return;
        setState(() {
          _selectedOfficeId = saved;
        });
      }
    } catch (_) {}
  }

  Future<void> _saveSelectedOffice(String? id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (id == null) {
        await prefs.remove('selected_office_id');
      } else {
        await prefs.setString('selected_office_id', id);
      }
    } catch (_) {}
  }

  bool get _hasSelectedOffice =>
      _selectedOfficeId != null &&
      _controller.allOffices.any((o) => o.officeId == _selectedOfficeId);

  void _syncOfficeSelection() {
    final offices = _controller.allOffices;
    if (offices.length == 1) {
      final onlyOfficeId = offices.first.officeId;
      if (_selectedOfficeId != onlyOfficeId) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          setState(() => _selectedOfficeId = onlyOfficeId);
        });
      }
      return;
    }

    if (_selectedOfficeId != null &&
        !offices.any((o) => o.officeId == _selectedOfficeId)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() => _selectedOfficeId = null);
      });
    }
  }

  @override
  void dispose() {
    _rightScrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  List<DateTime> _daysInMonth(DateTime month) {
    final first = DateTime(month.year, month.month, 1);
    final nextMonth = DateTime(first.year, first.month + 1, 1);
    final days = nextMonth.difference(first).inDays;
    return List.generate(days, (i) => DateTime(first.year, first.month, i + 1));
  }

  void _prevMonth() {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month - 1, 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _visibleMonth = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 1);
    });
  }

  bool _isWeekend(DateTime d) =>
      d.weekday == DateTime.saturday || d.weekday == DateTime.sunday;
  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  Color _getOfficeColor(String? officeId) {
    final colors = [
      Colors.blue.shade600,
      Colors.purple.shade600,
      Colors.teal.shade600,
      Colors.orange.shade600,
      Colors.green.shade700,
    ];
    if (officeId == null) return colors.first;
    final idx = officeId.hashCode.abs() % colors.length;
    return colors[idx];
  }

  void _onDayTapped(DateTime day) {
    setState(() => _selectedDay = day);
    if (!_hasSelectedOffice) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppStrings.tr('office_required'))));
      return;
    }

    final ds = _toDateString(day);
    final key = _holidayKeys[ds];
    if (key != null && key.currentContext != null) {
      Scrollable.ensureVisible(
        key.currentContext!,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
        alignment: 0.08,
      );
    }
  }

  String _toDateString(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  DateTime? _parseDateString(String value) {
    final parts = value.split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
  }

  String _formatDateForDisplay(String dateString) {
    final parsed = _parseDateString(dateString);
    if (parsed == null) return dateString;
    final monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${parsed.day.toString().padLeft(2, '0')} ${monthNames[parsed.month - 1]} ${parsed.year}';
  }

  List<Holiday> _holidaysForSelectedOffice() {
    final id = _selectedOfficeId;
    if (id == null) return <Holiday>[];
    return _controller.getHolidaysForOffice(id);
  }

  Set<String> _currentHolidayDates() {
    final id = _selectedOfficeId;
    if (id == null) return <String>{};
    return _controller
        .getHolidaysForOffice(id)
        .map((h) => h.dateString)
        .toSet();
  }

  Future<void> _openHolidayDialog({Holiday? holiday}) async {
    if (!_hasSelectedOffice) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AppStrings.tr('office_required'))));
      return;
    }

    final theme = Theme.of(context);
    final isEditing = holiday != null;

    final initialDate = holiday != null
        ? _parseDateString(holiday.dateString)
        : null;

    final dateCtrl = TextEditingController(
      text: initialDate != null ? _toDateString(initialDate) : '',
    );

    final descCtrl = TextEditingController(text: holiday?.description ?? '');

    DateTime? picked = initialDate;

    String? dateError;
    String? descError;

    final String initialDateStr = dateCtrl.text;
    final String initialDesc = descCtrl.text;
    bool hasChanged = false;

    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          return Dialog(
            backgroundColor: theme.colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: SizedBox(
              width: 420,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      height: 68,
                      width: 68,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withOpacity(0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isEditing
                            ? Icons.edit_calendar_rounded
                            : Icons.event_available_rounded,
                        size: 34,
                        color: theme.colorScheme.primary,
                      ),
                    ),

                    const SizedBox(height: 18),

                    Text(
                      isEditing
                          ? AppStrings.tr('edit')
                          : AppStrings.tr('add_holiday'),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 24),

                    TextField(
                      controller: dateCtrl,
                      readOnly: true,
                      decoration: InputDecoration(
                        labelText: AppStrings.tr('date_label'),
                        prefixIcon: const Icon(Icons.calendar_month_rounded),
                        filled: true,

                        errorText: dateError,

                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(width: 1.5),
                        ),

                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            width: 1.5,
                            color: Theme.of(
                              context,
                            ).colorScheme.outline.withOpacity(0.3),
                          ),
                        ),

                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: Theme.of(context).colorScheme.primary,
                            width: 1.5,
                          ),
                        ),

                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: Theme.of(context).colorScheme.error,
                            width: 1.5,
                          ),
                        ),

                        focusedErrorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: Theme.of(context).colorScheme.error,
                            width: 2,
                          ),
                        ),
                      ),
                      onTap: () async {
                        final now = DateTime.now();
                        final initial = picked ?? now;

                        final result = await showDatePicker(
                          context: ctx,
                          initialDate: initial,
                          firstDate: DateTime(now.year - 5),
                          lastDate: DateTime(now.year + 5),
                        );

                        if (result != null) {
                          picked = result;
                          dateCtrl.text = _toDateString(result);
                          dateError = null;
                          hasChanged =
                              dateCtrl.text != initialDateStr ||
                              descCtrl.text != initialDesc;
                          setState(() {});
                        }
                      },
                    ),

                    const SizedBox(height: 16),

                    TextField(
                      controller: descCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: AppStrings.tr('holiday_description'),
                        alignLabelWithHint: true,
                        prefixIcon: const Padding(
                          padding: EdgeInsets.only(bottom: 52),
                          child: Icon(Icons.description_outlined),
                        ),
                        filled: true,

                        errorText: descError,

                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(width: 1.5),
                        ),

                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: Theme.of(
                              context,
                            ).colorScheme.outline.withOpacity(0.3),
                            width: 1.5,
                          ),
                        ),

                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: Theme.of(context).colorScheme.primary,
                            width: 1.5,
                          ),
                        ),

                        errorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: Theme.of(context).colorScheme.error,
                            width: 1.5,
                          ),
                        ),

                        focusedErrorBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: Theme.of(context).colorScheme.error,
                            width: 2,
                          ),
                        ),
                      ),
                      onChanged: (_) {
                        if (descError != null) {
                          descError = null;
                        }
                        hasChanged =
                            dateCtrl.text != initialDateStr ||
                            descCtrl.text != initialDesc;
                        setState(() {});
                      },
                    ),

                    const SizedBox(height: 28),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(54),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: Text(AppStrings.tr('cancel')),
                          ),
                        ),

                        const SizedBox(width: 14),

                        Expanded(
                          child: FilledButton(
                            onPressed: (isEditing && !hasChanged)
                                ? null
                                : () async {
                                    final dateStr = dateCtrl.text.trim();

                                    final desc = descCtrl.text.trim();

                                    // reset inline errors
                                    dateError = null;
                                    descError = null;
                                    setState(() {});

                                    if (dateStr.isEmpty) {
                                      dateError = AppStrings.tr(
                                        'holiday_date_required',
                                      );
                                      setState(() {});
                                      return;
                                    }

                                    if (desc.isEmpty) {
                                      descError = AppStrings.tr(
                                        'holiday_description_required',
                                      );
                                      setState(() {});
                                      return;
                                    }

                                    try {
                                      final officeId = _selectedOfficeId;

                                      if (officeId == null) return;

                                      final existing = _controller
                                          .getHolidaysForOffice(officeId)
                                          .map((h) => h.dateString)
                                          .toSet();

                                      final isDuplicate =
                                          (!isEditing &&
                                              existing.contains(dateStr)) ||
                                          (isEditing &&
                                              dateStr != (holiday.dateString) &&
                                              existing.contains(dateStr));

                                      if (isDuplicate) {
                                        dateError = AppStrings.tr(
                                          'holiday_already_exists',
                                        );
                                        setState(() {});
                                        return;
                                      }

                                      if (isEditing) {
                                        await _controller.updateHolidayInOffice(
                                          officeId: officeId,
                                          oldDateString: holiday.dateString,
                                          newDateString: dateStr,
                                          description: desc,
                                        );
                                      } else {
                                        await _controller.addHolidayToOffice(
                                          officeId: officeId,
                                          dateString: dateStr,
                                          description: desc,
                                        );
                                      }

                                      if (mounted) {
                                        Navigator.of(ctx).pop();
                                      }
                                    } catch (e) {
                                      if (mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(content: Text(e.toString())),
                                        );
                                      }
                                    }
                                  },
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(54),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: Text(
                              AppStrings.tr(isEditing ? 'edit' : 'add'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmRemoveHoliday(String dateString) async {
    final theme = Theme.of(context);

    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => Dialog(
        backgroundColor: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: SizedBox(
          width: 380,
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  height: 65,
                  width: 65,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.delete_outline_rounded,
                    size: 34,
                    color: theme.colorScheme.error,
                  ),
                ),

                const SizedBox(height: 18),

                Text(
                  AppStrings.tr('remove'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  AppStrings.tr('confirm_remove_holiday'),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                    height: 1.4,
                  ),
                ),

                const SizedBox(height: 24),

                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(AppStrings.tr('cancel')),
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                      child: FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.colorScheme.error,
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(AppStrings.tr('remove')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (ok == true) {
      final officeId = _selectedOfficeId;
      if (officeId == null) return;

      await _controller.removeHolidayFromOffice(
        officeId: officeId,
        dateString: dateString,
      );
    }
  }

  Widget _buildCalendarWidget(Set<String> holidayDates) {
    final days = _daysInMonth(_visibleMonth);
    final monthLabel =
        '${_visibleMonth.year} - ${_visibleMonth.month.toString().padLeft(2, '0')}';
    final weekdayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    // Compute leading empty cells so the 1st of month aligns with its weekday.
    final firstWeekday = DateTime(
      _visibleMonth.year,
      _visibleMonth.month,
      1,
    ).weekday; // 1=Mon..7=Sun
    final leadingEmpty = firstWeekday - 1; // number of empty slots before day 1

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                onPressed: _prevMonth,
                icon: const Icon(Icons.chevron_left),
              ),
              Text(monthLabel, style: Theme.of(context).textTheme.titleLarge),
              IconButton(
                onPressed: _nextMonth,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: weekdayLabels
                .map(
                  (d) => Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.25,
            children: [
              // leading empty slots
              for (var i = 0; i < leadingEmpty; i++) const SizedBox.shrink(),
              // actual day cells
              ...days.map((day) {
                final ds = _toDateString(day);
                final hasHoliday = holidayDates.contains(ds);
                final isWeekend = _isWeekend(day);
                final isToday = _isToday(day);
                final sel = _selectedDay;
                final isSelected =
                    sel != null &&
                    sel.year == day.year &&
                    sel.month == day.month &&
                    sel.day == day.day;
                final officeColor = _getOfficeColor(_selectedOfficeId);

                return GestureDetector(
                  onTap: () => _onDayTapped(day),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    margin: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? officeColor.withOpacity(0.12)
                          : isToday
                          ? Theme.of(
                              context,
                            ).colorScheme.primary.withOpacity(0.08)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: hasHoliday
                          ? Border.all(
                              color: officeColor,
                              width: isSelected ? 2 : 1,
                            )
                          : null,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${day.day}',
                            style: TextStyle(
                              color: isWeekend
                                  ? Theme.of(
                                      context,
                                    ).colorScheme.onSurface.withOpacity(0.6)
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 6),
                          AnimatedOpacity(
                            opacity: hasHoliday ? 1 : 0,
                            duration: const Duration(milliseconds: 200),
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: officeColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHolidaysList() {
    if (!_hasSelectedOffice) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(AppStrings.tr('select_office_view_details')),
        ),
      );
    }

    final holidays = _holidaysForSelectedOffice();
    if (holidays.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(AppStrings.tr('no_holidays')),
        ),
      );
    }

    return Wrap(
      spacing: 14,
      runSpacing: 14,
      children: holidays.map((holiday) {
        final key = _holidayKeys.putIfAbsent(
          holiday.dateString,
          () => GlobalKey(),
        );
        final officeColor = _getOfficeColor(_selectedOfficeId);
        final parsedDate = _parseDateString(holiday.dateString);
        final isSelectedHoliday =
            parsedDate != null &&
            _selectedDay != null &&
            parsedDate.year == _selectedDay!.year &&
            parsedDate.month == _selectedDay!.month &&
            parsedDate.day == _selectedDay!.day;
        final cardElevation = isSelectedHoliday ? 6.0 : 2.0;

        return ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 250, maxWidth: 380),
          child: Card(
            key: key,
            elevation: cardElevation,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            child: InkWell(
              onTap: null,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: LinearGradient(
                    colors: [
                      officeColor.withOpacity(0.06),
                      Theme.of(context).colorScheme.surface.withOpacity(0.02),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  border: isSelectedHoliday
                      ? Border.all(color: officeColor, width: 2)
                      : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: officeColor,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.event,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _formatDateForDisplay(holiday.dateString),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        IconButton(
                          onPressed: () => _openHolidayDialog(holiday: holiday),
                          icon: const Icon(Icons.edit),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      holiday.description ?? '-',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () =>
                              _confirmRemoveHoliday(holiday.dateString),
                          icon: const Icon(Icons.delete_outline),
                          label: Text(AppStrings.tr('remove')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDrawer() => AdminSideBar(
    isCompact: true,
    holidaysSelected: true,
    onDashboardTap: () => _navigateTo(AppAdminRoute.adminDashboard),
    onStaffTap: () => _navigateTo(AppAdminRoute.staffManagement),
    onGeofencingTap: () => _navigateTo(AppAdminRoute.geofencing),
    onHolidaysTap: () => _navigateTo(AppAdminRoute.holidays),
    onLeaveRequestsTap: () => _navigateTo(AppAdminRoute.leaveRequests),
    onAnalyticsTap: () => _navigateTo(AppAdminRoute.analyticsReports),
    onAttendentRecordTap: () => _navigateTo(AppAdminRoute.attendentRecord),
    onSettingsTap: () => _navigateTo(AppAdminRoute.systemSettings),
  );

  void _navigateTo(String routeName) {
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false)
      Navigator.of(context).pop();
    if (mounted) Navigator.of(context).pushNamed(routeName);
  }

  Widget _buildDesktopSidebar() => AdminSideBar(
    isCompact: false,
    holidaysSelected: true,
    onDashboardTap: () => _navigateTo(AppAdminRoute.adminDashboard),
    onStaffTap: () => _navigateTo(AppAdminRoute.staffManagement),
    onGeofencingTap: () => _navigateTo(AppAdminRoute.geofencing),
    onHolidaysTap: () => _navigateTo(AppAdminRoute.holidays),
    onLeaveRequestsTap: () => _navigateTo(AppAdminRoute.leaveRequests),
    onAnalyticsTap: () => _navigateTo(AppAdminRoute.analyticsReports),
    onAttendentRecordTap: () => _navigateTo(AppAdminRoute.attendentRecord),
    onSettingsTap: () => _navigateTo(AppAdminRoute.systemSettings),
  );

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        ThemeManager(),
        LanguageManager(),
        _controller,
      ]),
      builder: (context, _) {
        _syncOfficeSelection();

        return LayoutBuilder(
          builder: (context, constraints) {
            final isDesktop = constraints.maxWidth >= 1000;

            return Scaffold(
              key: _scaffoldKey,
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              drawer: !isDesktop ? _buildDrawer() : null,
              floatingActionButton: _hasSelectedOffice
                  ? FloatingActionButton.extended(
                      onPressed: () => _openHolidayDialog(),
                      icon: const Icon(Icons.add),
                      label: Text(AppStrings.tr('add_holiday')),
                    )
                  : null,
              body: Row(
                children: [
                  if (isDesktop) _buildDesktopSidebar(),
                  Expanded(
                    child: Column(
                      children: [
                        AdminHeaderBar(_scaffoldKey, isCompact: !isDesktop),
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.all(isDesktop ? 32 : 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 18,
                                          vertical: 14,
                                        ),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            18,
                                          ),
                                          gradient: LinearGradient(
                                            colors: [
                                              Theme.of(context)
                                                  .colorScheme
                                                  .primary
                                                  .withOpacity(0.12),
                                              Theme.of(context)
                                                  .colorScheme
                                                  .tertiary
                                                  .withOpacity(0.16),
                                            ],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                          border: Border.all(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .outline
                                                .withOpacity(0.3),
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.celebration_outlined,
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.primary,
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(
                                                AppStrings.tr('holidays_title'),
                                                style: Theme.of(
                                                  context,
                                                ).textTheme.titleLarge,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 24),
                                if (_controller.allOffices.isEmpty)
                                  Center(
                                    child: Padding(
                                      padding: const EdgeInsets.all(32),
                                      child: Text(
                                        'No offices available',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodyMedium,
                                      ),
                                    ),
                                  )
                                else
                                  Expanded(
                                    child: SingleChildScrollView(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              bottom: 16,
                                            ),
                                            child: isDesktop
                                                ? Row(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Flexible(
                                                        flex: 7,
                                                        child: _buildCalendarWidget(
                                                          _currentHolidayDates(),
                                                        ),
                                                      ),
                                                      const SizedBox(width: 16),
                                                      Flexible(
                                                        flex: 4,
                                                        child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Row(
                                                              children: [
                                                                Expanded(
                                                                  child: AnimatedSwitcher(
                                                                    duration: const Duration(
                                                                      milliseconds:
                                                                          300,
                                                                    ),
                                                                    child: DropdownButtonFormField<String>(
                                                                      key: ValueKey(
                                                                        _selectedOfficeId,
                                                                      ),
                                                                      value:
                                                                          _hasSelectedOffice
                                                                          ? _selectedOfficeId
                                                                          : null,
                                                                      decoration: InputDecoration(
                                                                        hintText:
                                                                            AppStrings.tr(
                                                                              'select_office_placeholder',
                                                                            ),
                                                                        border:
                                                                            const OutlineInputBorder(),
                                                                      ),
                                                                      items: _controller
                                                                          .allOffices
                                                                          .map(
                                                                            (
                                                                              office,
                                                                            ) => DropdownMenuItem(
                                                                              value: office.officeId,
                                                                              child: Text(
                                                                                office.officeName,
                                                                              ),
                                                                            ),
                                                                          )
                                                                          .toList(),
                                                                      onChanged: (value) {
                                                                        _saveSelectedOffice(
                                                                          value,
                                                                        );
                                                                        setState(() {
                                                                          _selectedOfficeId =
                                                                              value;
                                                                        });
                                                                      },
                                                                    ),
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                            const SizedBox(
                                                              height: 12,
                                                            ),
                                                            SizedBox(
                                                              height: 520,
                                                              child: SingleChildScrollView(
                                                                controller:
                                                                    _rightScrollController,
                                                                child:
                                                                    _buildHolidaysList(),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                                  )
                                                : Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      _buildCalendarWidget(
                                                        _currentHolidayDates(),
                                                      ),
                                                      const SizedBox(
                                                        height: 12,
                                                      ),
                                                      Row(
                                                        children: [
                                                          Expanded(
                                                            child: DropdownButtonFormField<String>(
                                                              value:
                                                                  _hasSelectedOffice
                                                                  ? _selectedOfficeId
                                                                  : null,
                                                              decoration: InputDecoration(
                                                                labelText:
                                                                    AppStrings.tr(
                                                                      'office_label',
                                                                    ),
                                                                hintText:
                                                                    AppStrings.tr(
                                                                      'select_office_placeholder',
                                                                    ),
                                                                border:
                                                                    const OutlineInputBorder(),
                                                              ),
                                                              items: _controller
                                                                  .allOffices
                                                                  .map(
                                                                    (
                                                                      office,
                                                                    ) => DropdownMenuItem(
                                                                      value: office
                                                                          .officeId,
                                                                      child: Text(
                                                                        office
                                                                            .officeName,
                                                                      ),
                                                                    ),
                                                                  )
                                                                  .toList(),
                                                              onChanged: (value) {
                                                                _saveSelectedOffice(
                                                                  value,
                                                                );
                                                                setState(() {
                                                                  _selectedOfficeId =
                                                                      value;
                                                                });
                                                              },
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                      const SizedBox(
                                                        height: 12,
                                                      ),
                                                      _buildHolidaysList(),
                                                    ],
                                                  ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
