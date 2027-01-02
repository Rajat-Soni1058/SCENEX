import 'package:client/features/guard/flow/guard_success_screen.dart';
import 'package:client/services/api_client.dart';
import 'package:client/services/guard_auth_service.dart';
import 'package:client/services/guard_visit_service.dart';
import 'package:flutter/material.dart';

class GuardConflictResolutionScreen extends StatefulWidget {
  final String conflictType;
  final Map<String, dynamic> visitor;
  final Map<String, dynamic> previousActivity;

  const GuardConflictResolutionScreen({
    super.key,
    required this.conflictType,
    required this.visitor,
    required this.previousActivity,
  });

  @override
  State<GuardConflictResolutionScreen> createState() =>
      _GuardConflictResolutionScreenState();
}

class _GuardConflictResolutionScreenState
    extends State<GuardConflictResolutionScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _purposeController;
  late final TextEditingController _vehicleController;
  DateTime? _optionalTime;
  bool _isSubmitting = false;

  bool get _isEntryConflict => widget.conflictType == 'ENT';

  @override
  void initState() {
    super.initState();
    _purposeController = TextEditingController(
      text: _firstNonEmpty(
        widget.visitor['purpose'],
        widget.previousActivity['purpose'],
      ),
    );
    _vehicleController = TextEditingController(
      text: _firstNonEmpty(
        widget.visitor['vehicleNumber'],
        widget.previousActivity['vehicleNumber'],
      ),
    );
  }

  @override
  void dispose() {
    _purposeController.dispose();
    _vehicleController.dispose();
    super.dispose();
  }

  String _firstNonEmpty(dynamic first, dynamic second) {
    final firstValue = first?.toString().trim() ?? '';
    if (firstValue.isNotEmpty) return firstValue;
    return second?.toString() ?? '';
  }

  Future<void> _pickOptionalTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (date == null || !mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (time == null || !mounted) return;

    setState(() {
      _optionalTime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<Map<String, dynamic>> _complete() async {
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

    return GuardVisitService.completeScan(
      visitorId: visitorId,
      activity: _isEntryConflict ? 'entry' : 'exit',
      action: 'pass_this_time',
      organizationCode: organizationCode,
      purpose: _purposeController.text.trim(),
      vehicleNumber: _vehicleController.text.trim().toUpperCase(),
      lastEntryTime: !_isEntryConflict && _optionalTime != null
          ? _optionalTime!.toUtc().toIso8601String()
          : null,
      lastExitTime: _isEntryConflict && _optionalTime != null
          ? _optionalTime!.toUtc().toIso8601String()
          : null,
    );
  }

  Future<void> _resolve() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    try {
      final result = await _complete();
      if (!mounted) return;
      final outcome = result['outcome']?.toString();
      if (outcome != 'ENTRY SUCCESSFULL' && outcome != 'EXIT SUCCESSFULL') {
        throw ApiException(
          result['message']?.toString() ?? 'Unable to resolve the conflict.',
        );
      }

      final isEntry = outcome == 'ENTRY SUCCESSFULL';
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => GuardSuccessScreen(
            activity: isEntry
                ? GuardVisitActivity.entry
                : GuardVisitActivity.exit,
            visitorName: result['visitor'] is Map
                ? result['visitor']['name']?.toString()
                : widget.visitor['name']?.toString(),
            visitDate: result['visitDate']?.toString(),
            activityTime: (isEntry ? result['entryTime'] : result['exitTime'])
                ?.toString(),
          ),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final identityNumber =
        widget.visitor['identityNumber']?.toString().trim() ?? '';
    final title = _isEntryConflict
        ? 'ENTRY-ENTRY Conflict'
        : 'EXIT-EXIT Conflict';

    return Scaffold(
      backgroundColor: const Color(0xFFF3EFFF),
      body: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: _ConflictResolutionBackgroundPainter()),
          ),
          SafeArea(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _backButton(context),
                  ),
                  const SizedBox(height: 4),
                  Center(
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE9E1FF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        _isEntryConflict ? Icons.login : Icons.logout,
                        color: Color(0xFF6728D9),
                        size: 44,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Resolve & Continue',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF17143B),
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFF55566B),
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 20),
                  _card(
                    title: 'Visitor Details',
                    icon: Icons.person_outline,
                    children: [
                      _visitorRow(
                        Icons.person_outline,
                        'Name',
                        _display(widget.visitor['name']),
                      ),
                      _visitorRow(
                        Icons.email_outlined,
                        'Email',
                        _display(widget.visitor['email']),
                      ),
                      _visitorRow(
                        Icons.phone_outlined,
                        'Phone',
                        _display(widget.visitor['phoneNumber']),
                      ),
                      _visitorRow(
                        Icons.badge_outlined,
                        'Identity Number',
                        _display(identityNumber),
                        isLast: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _card(
                    title: _isEntryConflict
                        ? 'Last Exit Time (optional)'
                        : 'Last Entry Time (optional)',
                    icon: Icons.calendar_month_outlined,
                    children: [
                      OutlinedButton(
                        onPressed: _isSubmitting ? null : _pickOptionalTime,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF4A4B5E),
                          side: const BorderSide(color: Color(0xFFD7D4E0)),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.calendar_month_outlined,
                              color: Color(0xFF6728D9),
                              size: 20,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _optionalTime == null
                                    ? 'Select date and time'
                                    : _formatDateTime(_optionalTime!),
                              ),
                            ),
                            const Icon(Icons.chevron_right),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _card(
                    title: '',
                    children: [
                      _textField(
                        controller: _purposeController,
                        label: 'Purpose of Visit *',
                        icon: Icons.edit_outlined,
                        maxLength: 200,
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Purpose of visit is required';
                          }
                          return null;
                        },
                      ),
                      _textField(
                        controller: _vehicleController,
                        label: 'Vehicle Number',
                        icon: Icons.directions_car_outlined,
                        capitalization: TextCapitalization.characters,
                        maxLength: 40,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _primaryButton(
                    label: _isEntryConflict
                        ? 'Resolve & Record Entry'
                        : 'Resolve & Record Exit',
                    onPressed: _isSubmitting ? null : _resolve,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _backButton(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 2,
      child: IconButton(
        onPressed: _isSubmitting ? null : () => Navigator.maybePop(context),
        tooltip: 'Back',
        icon: const Icon(Icons.arrow_back, color: Color(0xFF17143B)),
      ),
    );
  }

  Widget _card({
    required String title,
    IconData? icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [
          BoxShadow(
            color: Color(0x10000000),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title.isNotEmpty) ...[
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, color: const Color(0xFF6728D9), size: 21),
                  const SizedBox(width: 8),
                ],
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF17143B),
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],
          ...children,
        ],
      ),
    );
  }

  Widget _visitorRow(
    IconData icon,
    String label,
    String value, {
    bool isLast = false,
  }) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Icon(icon, color: const Color(0xFF55566B), size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Color(0xFF55566B),
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF17143B),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!isLast)
          const Divider(height: 1, indent: 26, color: Color(0xFFE8E6ED)),
      ],
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    int? maxLength,
    TextCapitalization capitalization = TextCapitalization.none,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        validator: validator,
        maxLength: maxLength,
        textCapitalization: capitalization,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: const Color(0xFF6D6F80)),
          filled: true,
          fillColor: Colors.white,
          isDense: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(color: Color(0xFFD7D7E0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(color: Color(0xFFD7D7E0)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(11),
            borderSide: const BorderSide(
              color: Color(0xFF7540E4),
              width: 1.5,
            ),
          ),
        ),
      ),
    );
  }

  Widget _primaryButton({
    required String label,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      height: 54,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF8B45F5), Color(0xFF4D16C9)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 9),
                    const Icon(Icons.arrow_forward, size: 20),
                  ],
                ),
        ),
      ),
    );
  }

  String _display(dynamic value) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? 'Not available' : text;
  }

  String _formatDateTime(DateTime value) {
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
    final local = value.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour < 12 ? 'AM' : 'PM';
    return '${local.day} ${months[local.month - 1]} ${local.year}, '
        '$hour:$minute $period';
  }
}

class _ConflictResolutionBackgroundPainter extends CustomPainter {
  const _ConflictResolutionBackgroundPainter();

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
    covariant _ConflictResolutionBackgroundPainter oldDelegate,
  ) => false;
}
