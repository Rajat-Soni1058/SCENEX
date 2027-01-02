import 'package:flutter/material.dart';

enum GuardVisitActivity { entry, exit }

class GuardSuccessScreen extends StatelessWidget {
  final GuardVisitActivity activity;
  final String? visitorName;
  final String? visitDate;
  final String? activityTime;

  const GuardSuccessScreen({
    super.key,
    required this.activity,
    required this.visitorName,
    required this.visitDate,
    required this.activityTime,
  });

  static const Color _successGreen = Color(0xFF39B54A);
  static const Color _textColor = Color(0xFF222222);
  static const Color _mutedColor = Color(0xFF737373);

  @override
  Widget build(BuildContext context) {
    final isEntry = activity == GuardVisitActivity.entry;
    final name = _nonEmpty(visitorName);
    final date = _formatDate(visitDate);
    final time = _formatTime(activityTime);

    return Scaffold(
      backgroundColor: const Color(0xFF898A90),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Container(
                padding: const EdgeInsets.fromLTRB(22, 17, 22, 20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 22,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _SuccessMark(),
                    const SizedBox(height: 12),
                    Text(
                      isEntry ? 'Entry Successful' : 'Exit Successful',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _textColor,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 15),
                    if (name != null) _InfoRow(label: 'Name', value: name),
                    if (date != null) _InfoRow(label: 'Date', value: date),
                    if (time != null)
                      _InfoRow(
                        label: isEntry ? 'Entry Time' : 'Exit Time',
                        value: time,
                        showDivider: false,
                      ),
                    const SizedBox(height: 17),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.popUntil(context, (route) => route.isFirst);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF777A80),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'Done',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String? _nonEmpty(String? value) {
    final cleaned = value?.trim();
    return cleaned == null || cleaned.isEmpty ? null : cleaned;
  }

  static String? _formatDate(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final parts = value.trim().split('T').first.split('-');
    if (parts.length != 3) return null;

    final year = int.tryParse(parts[0]);
    final month = int.tryParse(parts[1]);
    final day = int.tryParse(parts[2]);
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

    if (year == null ||
        month == null ||
        day == null ||
        month < 1 ||
        month > 12) {
      return null;
    }
    final date = DateTime(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      return null;
    }

    return '$day ${months[month - 1]} $year';
  }

  static String? _formatTime(String? value) {
    final parsed = value == null ? null : DateTime.tryParse(value);
    if (parsed == null) return null;

    final local = parsed.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour < 12 ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool showDivider;

  const _InfoRow({
    required this.label,
    required this.value,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 38),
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
              style: const TextStyle(
                color: GuardSuccessScreen._mutedColor,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: GuardSuccessScreen._textColor,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SuccessMark extends StatelessWidget {
  const _SuccessMark();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 82,
      height: 82,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFEAF7EC),
            ),
          ),
          Container(
            width: 62,
            height: 62,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFD4EFD8),
            ),
          ),
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: GuardSuccessScreen._successGreen,
            ),
            child: const Icon(Icons.check, color: Colors.white, size: 29),
          ),
          const Positioned(left: 3, top: 26, child: _Dot(size: 5)),
          const Positioned(right: 7, top: 14, child: _Dot(size: 4)),
          const Positioned(right: 2, bottom: 24, child: _Dot(size: 4)),
          const Positioned(left: 12, bottom: 9, child: _Dot(size: 4)),
        ],
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  final double size;

  const _Dot({required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: GuardSuccessScreen._successGreen,
      ),
    );
  }
}
