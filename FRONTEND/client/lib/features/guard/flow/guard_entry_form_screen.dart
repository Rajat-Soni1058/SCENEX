import 'package:client/features/guard/flow/guard_success_screen.dart';
import 'package:client/services/guard_auth_service.dart';
import 'package:client/services/guard_visit_service.dart';
import 'package:flutter/material.dart';

class GuardEntryFormScreen extends StatefulWidget {
  final Map<String, dynamic> visitor;
  final String activity;
  final bool previewOnly;

  const GuardEntryFormScreen({
    super.key,
    required this.visitor,
    required this.activity,
    this.previewOnly = false,
  });

  @override
  State<GuardEntryFormScreen> createState() => _GuardEntryFormScreenState();
}

class _GuardEntryFormScreenState extends State<GuardEntryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _purposeController;
  late final TextEditingController _vehicleController;
  bool _isLoading = false;

  bool get _isEntry => widget.activity.toLowerCase() == 'entry';

  @override
  void initState() {
    super.initState();
    _purposeController = TextEditingController(
      text: widget.visitor['purpose']?.toString() ?? '',
    );
    _vehicleController = TextEditingController(
      text: widget.visitor['vehicleNumber']?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _purposeController.dispose();
    _vehicleController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;
    if (!_isEntry) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.previewOnly
                ? 'Exit form preview only. No exit was recorded.'
                : 'Exit form submission is not supported by the current backend.',
          ),
        ),
      );
      return;
    }
    setState(() => _isLoading = true);

    try {
      final profile = await GuardAuthService.getProfile();
      final organizationCode =
          profile?['organizationCode']?.toString().trim() ?? '';
      final visitorId = widget.visitor['visitorId']?.toString();
      if (organizationCode.isEmpty ||
          visitorId == null ||
          visitorId.trim().isEmpty) {
        throw Exception('Missing visitor or organization information');
      }

      final result = await GuardVisitService.completeScan(
        visitorId: visitorId,
        activity: 'entry',
        action: 'record_entry',
        organizationCode: organizationCode,
        purpose: _purposeController.text.trim(),
        vehicleNumber: _vehicleController.text.trim().toUpperCase(),
      );

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => GuardSuccessScreen(
            activity: GuardVisitActivity.entry,
            visitorName: result['visitor'] is Map
                ? result['visitor']['name']?.toString()
                : widget.visitor['name']?.toString(),
            visitDate: result['visitDate']?.toString(),
            activityTime: result['entryTime']?.toString(),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEntry = _isEntry;
    final visitorName = _visitorValue('name');
    final email = _visitorValue('email');
    final phoneNumber = _visitorValue('phoneNumber');
    final identityNumber = _visitorValue('identityNumber');

    return Scaffold(
      backgroundColor: const Color(0xFFF2EEFF),
      body: Stack(
        children: [
          // const Positioned.fill(
          //   child: CustomPaint(painter: _EntryFormBackgroundPainter()),
          // ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Material(
                      color: Colors.white,
                      shape: const CircleBorder(),
                      elevation: 2,
                      shadowColor: const Color(0x22000000),
                      child: IconButton(
                        onPressed: _isLoading
                            ? null
                            : () => Navigator.maybePop(context),
                        tooltip: 'Back',
                        icon: const Icon(
                          Icons.arrow_back,
                          color: Color(0xFF17143B),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE9E1FF),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(
                      isEntry ? Icons.login_rounded : Icons.exit_to_app,
                      color: Color(0xFF6125D9),
                      size: 43,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isEntry ? 'Record Entry' : 'Record Exit',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF17143B),
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isEntry
                        ? 'Verify visitor details and complete the entry details.'
                        : 'Verify visitor details and complete the exit details.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF555468), fontSize: 14),
                  ),
                  const SizedBox(height: 26),
                  _sectionCard(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.person_outline,
                              color: Color(0xFF6125D9),
                              size: 25,
                            ),
                            const SizedBox(width: 10),
                            const Expanded(
                              child: Text(
                                'Visitor Details',
                                style: TextStyle(
                                  color: Color(0xFF17143B),
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF0E9FF),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                'Registered Visitor',
                                style: TextStyle(
                                  color: Color(0xFF5125D5),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _visitorDetail(
                          Icons.person_outline,
                          'Name',
                          visitorName,
                        ),
                        _visitorDetail(Icons.mail_outline, 'Email', email),
                        _visitorDetail(
                          Icons.call_outlined,
                          'Phone',
                          phoneNumber,
                        ),
                        _visitorDetail(
                          Icons.badge_outlined,
                          'Identity Number',
                          identityNumber,
                          showDivider: false,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  Form(
                    key: _formKey,
                    child: _sectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.description_outlined,
                                color: Color(0xFF6125D9),
                                size: 25,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                isEntry ? 'Entry Details' : 'Exit Details',
                                style: const TextStyle(
                                  color: Color(0xFF17143B),
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          _fieldLabel('Purpose of Visit', required: true),
                          const SizedBox(height: 7),
                          TextFormField(
                            controller: _purposeController,
                            maxLength: 200,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: _entryInputDecoration(
                              hint: 'Enter purpose of visit...',
                              icon: Icons.edit_outlined,
                            ).copyWith(counterText: ''),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Purpose of visit is required';
                              }
                              return null;
                            },
                            onChanged: (_) => setState(() {}),
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                '${_purposeController.text.length} / 200',
                                style: const TextStyle(
                                  color: Color(0xFF555468),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 15),
                          _fieldLabel('Vehicle Number'),
                          const SizedBox(height: 7),
                          TextFormField(
                            controller: _vehicleController,
                            maxLength: 40,
                            textCapitalization: TextCapitalization.characters,
                            decoration: _entryInputDecoration(
                              hint: 'e.g. UP32AB1514',
                              icon: Icons.directions_car_outlined,
                            ).copyWith(counterText: ''),
                          ),
                          const Padding(
                            padding: EdgeInsets.only(top: 2),
                            child: Text(
                              'Optional',
                              style: TextStyle(
                                color: Color(0xFF666477),
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(15),
                      child: Ink(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF7937EB), Color(0xFF4A14BD)],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: InkWell(
                          onTap: _isLoading ? null : _submit,
                          borderRadius: BorderRadius.circular(15),
                          child: Center(
                            child: _isLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        isEntry
                                            ? 'Record Entry'
                                            : 'Record Exit',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      SizedBox(width: 10),
                                      const Icon(
                                        Icons.arrow_forward,
                                        color: Colors.white,
                                        size: 22,
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: OutlinedButton(
                      onPressed: _isLoading
                          ? null
                          : () => Navigator.maybePop(context),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF5125D5),
                        side: const BorderSide(
                          color: Color(0xFF7541D6),
                          width: 1.2,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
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
        ],
      ),
    );
  }

  String _visitorValue(String key) {
    final value = widget.visitor[key]?.toString().trim();
    return value == null || value.isEmpty ? '—' : value;
  }

  Widget _sectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFC9A4F5), width: 1.1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1B5125D5),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _visitorDetail(
    IconData icon,
    String label,
    String value, {
    bool showDivider = true,
  }) {
    return Container(
      constraints: const BoxConstraints(minHeight: 43),
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        border: showDivider
            ? const Border(bottom: BorderSide(color: Color(0xFFE8E3F0)))
            : null,
      ),
      child: Row(
        children: [
          Icon(icon, size: 21, color: const Color(0xFF66677B)),
          const SizedBox(width: 12),
          SizedBox(
            width: 116,
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFF55566B), fontSize: 14),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF17143B),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fieldLabel(String label, {bool required = false}) {
    return RichText(
      text: TextSpan(
        style: const TextStyle(
          color: Color(0xFF17143B),
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
        children: [
          TextSpan(text: label),
          if (required)
            const TextSpan(
              text: ' *',
              style: TextStyle(color: Color(0xFFD92D50)),
            ),
        ],
      ),
    );
  }

  InputDecoration _entryInputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF777587), fontSize: 14),
      prefixIcon: Icon(icon, color: const Color(0xFF6D6B80), size: 21),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFCDB8ED)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFCDB8ED)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF6E2DD8), width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD92D50)),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFD92D50), width: 1.4),
      ),
    );
  }
}

class _EntryFormBackgroundPainter extends CustomPainter {
  const _EntryFormBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final firstWave = Path()
      ..moveTo(0, size.height * 0.16)
      ..cubicTo(
        size.width * 0.25,
        size.height * 0.11,
        size.width * 0.37,
        size.height * 0.24,
        size.width * 0.59,
        size.height * 0.19,
      )
      ..cubicTo(
        size.width * 0.77,
        size.height * 0.15,
        size.width * 0.86,
        size.height * 0.12,
        size.width,
        size.height * 0.17,
      )
      ..lineTo(size.width, size.height * 0.31)
      ..cubicTo(
        size.width * 0.76,
        size.height * 0.26,
        size.width * 0.54,
        size.height * 0.34,
        size.width * 0.31,
        size.height * 0.29,
      )
      ..cubicTo(
        size.width * 0.14,
        size.height * 0.25,
        size.width * 0.07,
        size.height * 0.27,
        0,
        size.height * 0.30,
      )
      ..close();
    canvas.drawPath(firstWave, Paint()..color = const Color(0xFFEAE2FF));

    final secondWave = Path()
      ..moveTo(0, size.height * 0.20)
      ..cubicTo(
        size.width * 0.21,
        size.height * 0.15,
        size.width * 0.35,
        size.height * 0.30,
        size.width * 0.58,
        size.height * 0.25,
      )
      ..cubicTo(
        size.width * 0.78,
        size.height * 0.21,
        size.width * 0.89,
        size.height * 0.16,
        size.width,
        size.height * 0.21,
      )
      ..lineTo(size.width, size.height * 0.34)
      ..cubicTo(
        size.width * 0.78,
        size.height * 0.30,
        size.width * 0.53,
        size.height * 0.38,
        size.width * 0.30,
        size.height * 0.33,
      )
      ..cubicTo(
        size.width * 0.14,
        size.height * 0.29,
        size.width * 0.06,
        size.height * 0.31,
        0,
        size.height * 0.34,
      )
      ..close();
    canvas.drawPath(secondWave, Paint()..color = const Color(0xFFF8F5FF));
  }

  @override
  bool shouldRepaint(covariant _EntryFormBackgroundPainter oldDelegate) =>
      false;
}
