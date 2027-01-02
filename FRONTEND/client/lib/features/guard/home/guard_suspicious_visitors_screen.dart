import 'package:client/services/guard_visit_service.dart';
import 'package:flutter/material.dart';

class GuardSuspiciousVisitorsScreen extends StatefulWidget {
  const GuardSuspiciousVisitorsScreen({super.key});

  @override
  State<GuardSuspiciousVisitorsScreen> createState() =>
      _GuardSuspiciousVisitorsScreenState();
}

class _GuardSuspiciousVisitorsScreenState
    extends State<GuardSuspiciousVisitorsScreen> {
  late Future<Map<String, dynamic>> _recordsFuture;

  @override
  void initState() {
    super.initState();
    _recordsFuture = GuardVisitService.searchSuspiciousVisitors();
  }

  void _reload() {
    setState(
      () => _recordsFuture = GuardVisitService.searchSuspiciousVisitors(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F5FD),
      appBar: AppBar(
        title: const Text('Suspicious Visitors'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _recordsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _MessageState(
              message: snapshot.error.toString(),
              onRetry: _reload,
            );
          }

          final value = snapshot.data?['records'];
          if (value is! List) {
            return _MessageState(
              message: 'Suspicious visitor response is unavailable.',
              onRetry: _reload,
            );
          }
          if (value.isEmpty) {
            return _MessageState(
              message:
                  snapshot.data?['message']?.toString() ??
                  'No suspicious visitors found.',
              onRetry: _reload,
            );
          }

          final records = value
              .whereType<Map>()
              .map((record) => Map<String, dynamic>.from(record))
              .toList();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Marked records',
                        style: TextStyle(
                          color: Color(0xFF17143B),
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFEBEB),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        records.length.toString(),
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              ...records.map(
                (record) => _SuspiciousVisitorCard(record: record),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SuspiciousVisitorCard extends StatelessWidget {
  final Map<String, dynamic> record;

  const _SuspiciousVisitorCard({required this.record});

  @override
  Widget build(BuildContext context) {
    final visitor = _map(record['visitor']);
    final guard = _map(record['guard']);
    final name = visitor?['name']?.toString().trim();
    final phoneNumber = visitor?['phoneNumber']?.toString().trim();
    final identityNumber = visitor?['identityNumber']?.toString().trim();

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
            backgroundColor: Color(0xFFFFEBEB),
            child: Icon(Icons.gpp_bad_outlined, color: Colors.red),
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
                  _VisitorInfoLine(
                    icon: Icons.phone_outlined,
                    label: 'Phone number',
                    value: phoneNumber,
                  ),
                if (identityNumber != null && identityNumber.isNotEmpty) ...[
                  if (phoneNumber != null && phoneNumber.isNotEmpty)
                    const SizedBox(height: 5),
                  _VisitorInfoLine(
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
            _DetailLine(
              label: 'Attempted activity',
              value: _formatActivity(record['attemptedActivity']),
            ),
            _DetailLine(
              label: 'Previous activity',
              value: _formatActivity(record['previousActivity']),
            ),
            _DetailLine(
              label: 'Conflict',
              value: _formatConflict(record['conflictType']),
            ),
            _DetailLine(
              label: 'Marked at',
              value: _formatDateTime(record['markedAt']?.toString() ?? ''),
            ),
            _DetailLine(
              label: 'Marked by',
              value: guard?['name']?.toString() ?? '',
              isLast: true,
            ),
          ],
        ),
      ),
    );
  }

  static Map<String, dynamic>? _map(dynamic value) {
    if (value is! Map) return null;
    return Map<String, dynamic>.from(value);
  }

  static String _formatActivity(dynamic value) {
    switch (value?.toString().toLowerCase()) {
      case 'entry':
        return 'Entry';
      case 'exit':
        return 'Exit';
      default:
        return value?.toString() ?? '';
    }
  }

  static String _formatConflict(dynamic value) {
    switch (value?.toString().toUpperCase()) {
      case 'ENT':
        return 'Entry-entry conflict';
      case 'EXT':
        return 'Exit-exit conflict';
      default:
        return value?.toString() ?? '';
    }
  }

  static String _formatDateTime(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    final local = date.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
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
    return '${local.day} ${months[local.month - 1]} ${local.year}, '
        '$hour:$minute ${local.hour < 12 ? 'AM' : 'PM'}';
  }
}

class _VisitorInfoLine extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _VisitorInfoLine({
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

class _DetailLine extends StatelessWidget {
  final String label;
  final String value;
  final bool isLast;

  const _DetailLine({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    if (value.trim().isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: Color(0xFFE9E5EF))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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
              style: const TextStyle(
                color: Color(0xFF383143),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _MessageState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE8E2F5)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.gpp_bad_outlined,
                color: Color(0xFF8B7BAE),
                size: 34,
              ),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: onRetry,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
