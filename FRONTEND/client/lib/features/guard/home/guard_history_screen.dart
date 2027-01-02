import 'package:client/services/guard_auth_service.dart';
import 'package:client/services/guard_visit_service.dart';
import 'package:client/features/guard/home/guard_organization_setup_screen.dart';
import 'package:flutter/material.dart';

class GuardHistoryScreen extends StatefulWidget {
  final DateTime initialDate;
  final bool currentlyInsideOnly;
  final bool todayOnly;

  const GuardHistoryScreen({
    super.key,
    required this.initialDate,
    this.currentlyInsideOnly = false,
    this.todayOnly = false,
  });

  @override
  State<GuardHistoryScreen> createState() => _GuardHistoryScreenState();
}

class _GuardHistoryScreenState extends State<GuardHistoryScreen> {
  late DateTime _selectedDate;
  late bool _currentlyInsideOnly;
  late Future<Map<String, dynamic>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.todayOnly ? _indiaToday() : widget.initialDate;
    _currentlyInsideOnly = widget.currentlyInsideOnly;
    _historyFuture = _loadHistory();
  }

  Future<Map<String, dynamic>> _loadHistory() async {
    final profile = await GuardAuthService.getProfile();
    final organizationCode = profile?['organizationCode']?.toString() ?? '';
    if (organizationCode.trim().isEmpty) {
      throw const GuardOrganizationCodeMissingException();
    }

    final response = await GuardVisitService.searchHistory(
      organizationCode: organizationCode,
      date: _dateKey(_selectedDate),
    );
    _validateResponse(response);
    return response;
  }

  void _reload() {
    setState(() => _historyFuture = _loadHistory());
  }

  Future<void> _openOrganizationSetup() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const GuardOrganizationSetupScreen()),
    );
    if (updated == true && mounted) _reload();
  }

  Future<void> _chooseDate() async {
    final today = _indiaToday();
    final selected = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: today,
    );
    if (selected == null || !mounted) return;

    setState(() {
      _selectedDate = selected;
      _historyFuture = _loadHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F5FD),
      appBar: AppBar(
        title: Text(widget.todayOnly ? "Today's Visitors" : 'Visitor History'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        actions: widget.todayOnly
            ? null
            : [
                IconButton(
                  tooltip: 'Choose date',
                  onPressed: _chooseDate,
                  icon: const Icon(Icons.calendar_month),
                ),
              ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _historyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _ErrorState(
              message: snapshot.error.toString(),
              onRetry: _reload,
              onConnectOrganization:
                  snapshot.error is GuardOrganizationCodeMissingException
                  ? _openOrganizationSetup
                  : null,
            );
          }
          if (!snapshot.hasData) {
            return _ErrorState(
              message: 'Visitor history response is unavailable.',
              onRetry: _reload,
            );
          }

          final response = snapshot.data!;
          final records = _recordsFrom(response);
          final shownRecords = _currentlyInsideOnly
              ? records.where(_isCurrentlyInside).toList()
              : records;
          final summary = _summaryFrom(response);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (!widget.todayOnly) ...[
                _DateCard(date: response['date'] as String, onTap: _chooseDate),
                const SizedBox(height: 12),
              ],
              Row(
                children: [
                  Expanded(
                    child: _CountCard(
                      label: 'Visitors',
                      count: summary['totalVisitors']!,
                      icon: Icons.people,
                      background: const Color(0xFFE5F5EC),
                      iconColor: Colors.green,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _CountCard(
                      label: 'Entries',
                      count: summary['totalEntries']!,
                      icon: Icons.login,
                      background: const Color(0xFFE6F0FF),
                      iconColor: Colors.blue,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _CountCard(
                      label: 'Exits',
                      count: summary['totalExits']!,
                      icon: Icons.logout,
                      background: const Color(0xFFFFEBEB),
                      iconColor: Colors.red,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE8E2F5)),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Currently inside',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Show visitors without a recorded exit',
                            style: TextStyle(
                              color: Colors.black54,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Switch.adaptive(
                      value: _currentlyInsideOnly,
                      activeTrackColor: const Color(0xFF6728D9),
                      onChanged: (value) {
                        setState(() => _currentlyInsideOnly = value);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                _currentlyInsideOnly ? 'Currently inside' : 'Visitors',
                style: const TextStyle(
                  color: Color(0xFF17143B),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              if (shownRecords.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.people_outline,
                        color: Color(0xFF8B7BAE),
                        size: 34,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _currentlyInsideOnly
                            ? 'No visitors currently inside.'
                            : response['message']?.toString() ??
                                  'No visitor records found.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.black54),
                      ),
                    ],
                  ),
                )
              else
                ...shownRecords.map(
                  (record) => _VisitorRecordCard(record: record),
                ),
            ],
          );
        },
      ),
    );
  }

  static DateTime _indiaToday() {
    final now = DateTime.now().toUtc().add(
      const Duration(hours: 5, minutes: 30),
    );
    return DateTime(now.year, now.month, now.day);
  }

  static String _dateKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  static void _validateResponse(Map<String, dynamic> response) {
    final date = response['date'];
    if (date is! String || DateTime.tryParse('${date}T00:00:00Z') == null) {
      throw const FormatException(
        'Visitor history response has an invalid date.',
      );
    }
    final records = response['records'];
    if (records is! List) {
      throw const FormatException('Visitor history response has no records.');
    }
    _summaryFrom(response);
    for (final record in records) {
      if (record is! Map) {
        throw const FormatException(
          'Visitor history contains an invalid record.',
        );
      }
      _activitiesFrom(Map<String, dynamic>.from(record));
    }
  }

  static Map<String, int> _summaryFrom(Map<String, dynamic> response) {
    final value = response['summary'];
    if (value is! Map) {
      throw const FormatException('Visitor history response has no summary.');
    }

    int readCount(String key) {
      final count = value[key];
      if (count is! num) {
        throw FormatException('Visitor history has an invalid $key count.');
      }
      return count.toInt();
    }

    return {
      'totalVisitors': readCount('totalVisitors'),
      'totalEntries': readCount('totalEntries'),
      'totalExits': readCount('totalExits'),
    };
  }

  static List<Map<String, dynamic>> _recordsFrom(
    Map<String, dynamic> response,
  ) {
    return (response['records'] as List)
        .map((record) => Map<String, dynamic>.from(record as Map))
        .toList();
  }

  static List<Map<String, dynamic>> _activitiesFrom(
    Map<String, dynamic> record,
  ) {
    final value = record['activity'];
    if (value is! List) {
      throw const FormatException('Visitor history record has no activity.');
    }

    return value.map((activity) {
      if (activity is! Map) {
        throw const FormatException(
          'Visitor history contains invalid activity.',
        );
      }
      return Map<String, dynamic>.from(activity);
    }).toList();
  }

  static bool _isCurrentlyInside(Map<String, dynamic> record) {
    final activities = _activitiesFrom(record);
    if (activities.isEmpty) return false;
    final latest = activities.last;
    return latest['entryTime'] != null && latest['exitTime'] == null;
  }
}

class _DateCard extends StatelessWidget {
  final String date;
  final VoidCallback onTap;

  const _DateCard({required this.date, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: const Icon(Icons.event, color: Color(0xFF5125D5)),
        title: const Text('Selected date'),
        subtitle: Text(_formatDate(date)),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }

  static String _formatDate(String value) {
    final parts = value.split('-');
    if (parts.length != 3) return value;
    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
    if (year == null ||
        month == null ||
        day == null ||
        month < 1 ||
        month > 12) {
      return value;
    }
    const months = [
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
    return '$day ${months[month - 1]} $year';
  }
}

class _CountCard extends StatelessWidget {
  final String label;
  final int count;
  final IconData icon;
  final Color background;
  final Color iconColor;

  const _CountCard({
    required this.label,
    required this.count,
    required this.icon,
    required this.background,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 112,
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: iconColor, size: 25),
          const SizedBox(height: 5),
          Text(
            count.toString(),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}

class _VisitorRecordCard extends StatelessWidget {
  final Map<String, dynamic> record;

  const _VisitorRecordCard({required this.record});

  @override
  Widget build(BuildContext context) {
    final activities = _GuardHistoryScreenState._activitiesFrom(record);
    final name = record['name']?.toString().trim();
    final phoneNumber = record['phoneNumber']?.toString().trim();
    final identityNumber =
        (record['identityNumber'] ??
                record['aadhaarNumber'] ??
                record['aadharNumber'] ??
                record['adharNumber'])
            ?.toString()
            .trim();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE8E2F5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: const CircleAvatar(
            backgroundColor: Color(0xFFEDE7FC),
            child: Icon(Icons.person_outline, color: Color(0xFF6728D9)),
          ),
          title: Text(
            name == null || name.isEmpty ? 'Visitor' : name,
            style: const TextStyle(
              color: Color(0xFF17143B),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (phoneNumber != null && phoneNumber.isNotEmpty)
                  _VisitorContactLine(
                    icon: Icons.phone_outlined,
                    label: 'Phone number',
                    value: phoneNumber,
                  ),
                if (identityNumber != null && identityNumber.isNotEmpty) ...[
                  if (phoneNumber != null && phoneNumber.isNotEmpty)
                    const SizedBox(height: 5),
                  _VisitorContactLine(
                    icon: Icons.badge_outlined,
                    label: 'Aadhaar number',
                    value: identityNumber,
                  ),
                ],
                if ((phoneNumber == null || phoneNumber.isEmpty) &&
                    (identityNumber == null || identityNumber.isEmpty))
                  const Text(
                    'No contact details available',
                    style: TextStyle(color: Colors.black54, fontSize: 12),
                  ),
              ],
            ),
          ),
          children: [
            const Divider(height: 8),
            if (activities.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  'No visit details available for this day.',
                  style: TextStyle(color: Colors.black54),
                ),
              )
            else
              for (var index = 0; index < activities.length; index++) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activities.length > 1
                            ? 'Visit ${index + 1}'
                            : 'Visit details',
                        style: const TextStyle(
                          color: Color(0xFF5125D5),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      _ActivityDetails(activity: activities[index]),
                    ],
                  ),
                ),
              ],
          ],
        ),
      ),
    );
  }
}

class _VisitorContactLine extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _VisitorContactLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: const Color(0xFF6728D9)),
          const SizedBox(width: 5),
          Text(
            '$label: ',
            style: const TextStyle(
              color: Color(0xFF5E566B),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Color(0xFF383143), fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityDetails extends StatelessWidget {
  final Map<String, dynamic> activity;

  const _ActivityDetails({required this.activity});

  @override
  Widget build(BuildContext context) {
    final hasDetails =
        _hasValue(activity['purpose']) ||
        _hasValue(activity['vehicleNumber']) ||
        _hasValue(activity['entryTime']) ||
        _hasValue(activity['exitTime']);

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8F6FC),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          if (_hasValue(activity['purpose']))
            _DetailRow(label: 'Purpose', value: activity['purpose'].toString()),
          if (_hasValue(activity['vehicleNumber']))
            _DetailRow(
              label: 'Vehicle Number',
              value: activity['vehicleNumber'].toString(),
            ),
          if (activity['entryTime'] != null)
            _DetailRow(
              label: 'Entry Time',
              value: _formatTime(activity['entryTime']),
            ),
          if (activity['exitTime'] != null)
            _DetailRow(
              label: 'Exit Time',
              value: _formatTime(activity['exitTime']),
              showDivider: false,
            ),
          if (!hasDetails)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'No visit details available.',
                style: TextStyle(color: Colors.black54),
              ),
            ),
        ],
      ),
    );
  }

  static bool _hasValue(dynamic value) {
    return value != null && value.toString().trim().isNotEmpty;
  }

  static String _formatTime(dynamic value) {
    final parsed = DateTime.tryParse(value.toString());
    if (parsed == null) return value.toString();
    final local = parsed.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${local.hour < 12 ? 'AM' : 'PM'}';
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final bool showDivider;

  const _DetailRow({
    required this.label,
    required this.value,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        border: showDivider
            ? const Border(bottom: BorderSide(color: Color(0xFFE9E9E9)))
            : null,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Colors.black54, fontSize: 13),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final VoidCallback? onConnectOrganization;

  const _ErrorState({
    required this.message,
    required this.onRetry,
    this.onConnectOrganization,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            if (onConnectOrganization != null)
              TextButton.icon(
                onPressed: onConnectOrganization,
                icon: const Icon(Icons.business_outlined),
                label: const Text('Add organization code'),
              ),
            OutlinedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
