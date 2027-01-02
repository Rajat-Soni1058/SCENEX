import 'package:client/features/guard/flow/guard_conflict_resolution_screen.dart';
import 'package:client/services/api_client.dart';
import 'package:client/services/guard_auth_service.dart';
import 'package:client/services/guard_visit_service.dart';
import 'package:flutter/material.dart';

class GuardConflictScreen extends StatefulWidget {
  final String conflictType;
  final Map<String, dynamic> visitor;
  final Map<String, dynamic> previousActivity;
  final String? message;
  final String? previousVisitDate;
  final bool allowSuspicious;

  const GuardConflictScreen({
    super.key,
    required this.conflictType,
    required this.visitor,
    required this.previousActivity,
    this.message,
    this.previousVisitDate,
    this.allowSuspicious = true,
  });

  @override
  State<GuardConflictScreen> createState() => _GuardConflictScreenState();
}

class _GuardConflictScreenState extends State<GuardConflictScreen> {
  bool _isLoading = false;

  bool get _isEntryConflict => widget.conflictType == 'ENT';
  bool get _canMarkSuspicious =>
      widget.allowSuspicious &&
      (widget.conflictType == 'ENT' || widget.conflictType == 'EXT');

  void _openResolution() {
    if (_isLoading) return;
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => GuardConflictResolutionScreen(
          conflictType: widget.conflictType,
          visitor: widget.visitor,
          previousActivity: widget.previousActivity,
        ),
      ),
    );
  }

  Future<void> _confirmMarkSuspicious() async {
    if (_isLoading) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Mark visitor as suspicious?'),
        content: const Text(
          "Are you sure you want to mark this visitor as suspicious? This records the conflict and increases the visitor's suspicious count. Their account may be blocked after repeated reports.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFE44852),
              foregroundColor: Colors.white,
            ),
            child: const Text('Mark suspicious'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await _markSuspicious();
  }

  Future<void> _markSuspicious() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      final profile = await GuardAuthService.getProfile();
      final organizationCode =
          profile?['organizationCode']?.toString().trim() ?? '';
      final visitorId = widget.visitor['visitorId']?.toString().trim() ?? '';
      if (organizationCode.isEmpty) {
        throw const ApiException('Organization code is missing.');
      }
      if (visitorId.isEmpty) {
        throw const ApiException('Visitor information is missing.');
      }

      final result = await GuardVisitService.completeScan(
        visitorId: visitorId,
        activity: _isEntryConflict ? 'entry' : 'exit',
        action: 'mark_suspicious',
        organizationCode: organizationCode,
      );
      if (!mounted) return;
      if (result['outcome']?.toString() != 'SUSPICIOUS_MARKED') {
        throw ApiException(
          result['message']?.toString() ??
              'Unable to mark this visitor as suspicious.',
        );
      }

      final messenger = ScaffoldMessenger.of(context);
      final responseMessage = result['message']?.toString().trim();
      final message = responseMessage == null || responseMessage.isEmpty
          ? 'Visitor marked as suspicious.'
          : responseMessage;
      setState(() => _isLoading = false);
      Navigator.popUntil(context, (route) => route.isFirst);
      messenger.showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString()), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted && _isLoading) setState(() => _isLoading = false);
    }
  }

  void _cancel() {
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final visitorName = _display(widget.visitor['name'], 'Visitor');
    final identityNumber = _display(
      widget.visitor['identityNumber'],
      'Not available',
    );
    final entryTime = _formatTime(widget.previousActivity['entryTime']);
    final exitTime = _formatTime(widget.previousActivity['exitTime']);
    final visitDate = _formatDate(
      widget.previousVisitDate ??
          widget.previousActivity['visitDate'] ??
          widget.previousActivity['entryTime'] ??
          widget.previousActivity['exitTime'],
    );

    return Scaffold(
      backgroundColor: const Color(0xFFF3EFFF),
      body: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: _ConflictDetectedBackgroundPainter()),
          ),
          SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Material(
                        color: Colors.white,
                        shape: const CircleBorder(),
                        elevation: 2,
                        child: IconButton(
                          onPressed: _isLoading ? null : _cancel,
                          tooltip: 'Back',
                          icon: const Icon(
                            Icons.arrow_back,
                            color: Color(0xFF17143B),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Center(
                      child: Container(
                        width: 88,
                        height: 88,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE9E1FF),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: const Icon(
                          Icons.warning_amber_rounded,
                          color: Color(0xFF6728D9),
                          size: 59,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Activity Conflict Detected',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF17143B),
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'A conflicting visitor activity was found\nin the previous record.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFF626376),
                        fontSize: 16,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _visitorCard(visitorName, identityNumber),
                    const SizedBox(height: 12),
                    _previousActivityCard(
                      entryTime: entryTime,
                      exitTime: exitTime,
                      visitDate: visitDate,
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Choose an Action',
                      style: TextStyle(
                        color: Color(0xFF17143B),
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _actionCard(
                      title: 'Resolve & Continue',
                      subtitle:
                          'Resolve the conflict and accept current request',
                      icon: Icons.sync,
                      color: const Color(0xFF6728D9),
                      onTap: _isLoading ? null : _openResolution,
                    ),
                    if (_canMarkSuspicious) ...[
                      const SizedBox(height: 10),
                      _actionCard(
                        title: 'Mark as Suspicious',
                        subtitle: 'Record this activity as suspicious',
                        icon: Icons.gpp_maybe_outlined,
                        color: const Color(0xFFE44852),
                        onTap: _isLoading ? null : _confirmMarkSuspicious,
                        isLoading: _isLoading,
                      ),
                    ],
                    const SizedBox(height: 10),
                    _actionCard(
                      title: 'Cancel',
                      subtitle: 'Cancel and back to Home Page',
                      icon: Icons.cancel_outlined,
                      color: const Color(0xFF55566B),
                      onTap: _isLoading ? null : _cancel,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _visitorCard(String name, String identityNumber) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFF0EAFE),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.person_outline,
              color: Color(0xFF6728D9),
              size: 30,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF17143B),
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'ID: $identityNumber',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF626376),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF0EAFE),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Registered Visitor',
              style: TextStyle(
                color: Color(0xFF6728D9),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _previousActivityCard({
    required String entryTime,
    required String exitTime,
    required String visitDate,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 14, 15, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.calendar_month_outlined,
                color: Color(0xFF53566B),
                size: 21,
              ),
              const SizedBox(width: 9),
              const Text(
                'Previous Activity',
                style: TextStyle(
                  color: Color(0xFF17143B),
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _activityRow(
            icon: _isEntryConflict ? Icons.login : Icons.logout,
            label: 'Activity',
            value: _isEntryConflict ? 'Entry' : 'Exit',
            chipColor: const Color(0xFFF0EAFE),
            textColor: const Color(0xFF6728D9),
          ),
          _activityRow(
            icon: Icons.access_time,
            label: 'Entry Time',
            value: entryTime,
          ),
          _activityRow(
            icon: Icons.access_time,
            label: 'Exit Time',
            value: exitTime,
            isLast: false,
            chipColor: exitTime == 'Not Recorded'
                ? const Color(0xFFFFE8EA)
                : null,
            textColor: exitTime == 'Not Recorded'
                ? const Color(0xFFD93442)
                : null,
          ),
          _activityRow(
            icon: Icons.calendar_month_outlined,
            label: 'Visit Date',
            value: visitDate,
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _activityRow({
    required IconData icon,
    required String label,
    required String value,
    bool isLast = false,
    Color? chipColor,
    Color? textColor,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            children: [
              Icon(icon, color: const Color(0xFF55566B), size: 19),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF55566B),
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              if (chipColor != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: chipColor,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    value,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                Text(
                  value,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    color: textColor ?? const Color(0xFF17143B),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
        ),
        if (!isLast)
          const Divider(height: 1, indent: 28, color: Color(0xFFE8E6ED)),
      ],
    );
  }

  Widget _actionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback? onTap,
    bool isLoading = false,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: isLoading
                    ? Padding(
                        padding: const EdgeInsets.all(15),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: color,
                        ),
                      )
                    : Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: color,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Color(0xFF55566B),
                        fontSize: 13,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right, color: Color(0xFF25243E)),
            ],
          ),
        ),
      ),
    );
  }

  String _display(dynamic value, String fallback) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }

  String _formatTime(dynamic value) {
    if (value == null) return 'Not Recorded';
    final parsed = DateTime.tryParse(value.toString());
    if (parsed == null) return value.toString();
    final local = parsed.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${local.hour < 12 ? 'AM' : 'PM'}';
  }

  String _formatDate(dynamic value) {
    if (value == null) return 'Not available';
    final parsed = DateTime.tryParse(value.toString());
    if (parsed == null) return value.toString();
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
    final local = parsed.toLocal();
    return '${months[local.month - 1]} ${local.day}, ${local.year}';
  }
}

class _ConflictDetectedBackgroundPainter extends CustomPainter {
  const _ConflictDetectedBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final wave = Path()
      ..moveTo(0, size.height * 0.15)
      ..cubicTo(
        size.width * 0.18,
        size.height * 0.19,
        size.width * 0.30,
        size.height * 0.26,
        size.width * 0.53,
        size.height * 0.20,
      )
      ..cubicTo(
        size.width * 0.75,
        size.height * 0.14,
        size.width * 0.88,
        size.height * 0.17,
        size.width,
        size.height * 0.11,
      )
      ..lineTo(size.width, size.height * 0.29)
      ..cubicTo(
        size.width * 0.79,
        size.height * 0.36,
        size.width * 0.54,
        size.height * 0.28,
        size.width * 0.33,
        size.height * 0.34,
      )
      ..cubicTo(
        size.width * 0.15,
        size.height * 0.39,
        size.width * 0.08,
        size.height * 0.28,
        0,
        size.height * 0.32,
      )
      ..close();
    canvas.drawPath(wave, Paint()..color = const Color(0xFFE9E1FF));
  }

  @override
  bool shouldRepaint(
    covariant _ConflictDetectedBackgroundPainter oldDelegate,
  ) => false;
}
