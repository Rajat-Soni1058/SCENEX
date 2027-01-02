import 'package:client/features/guard/flow/guard_conflict_screen.dart';
import 'package:client/features/guard/flow/guard_entry_form_screen.dart';
import 'package:client/features/guard/flow/guard_success_screen.dart';
import 'package:client/services/guard_auth_service.dart';
import 'package:client/services/guard_visit_service.dart';
import 'package:flutter/material.dart';

class GuardAadhaarEntryScreen extends StatefulWidget {
  const GuardAadhaarEntryScreen({super.key});

  @override
  State<GuardAadhaarEntryScreen> createState() =>
      _GuardAadhaarEntryScreenState();
}

class _GuardAadhaarEntryScreenState extends State<GuardAadhaarEntryScreen> {
  final TextEditingController _aadhaarController = TextEditingController();
  bool _isLoading = false;
  String _activity = 'entry';

  @override
  void dispose() {
    _aadhaarController.dispose();
    super.dispose();
  }

  Future<void> _markEntry() async {
    final aadhaar = _aadhaarController.text.trim();
    if (aadhaar.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter identity number')));
      return;
    }
    if (!RegExp(r'^\d{12}$').hasMatch(aadhaar)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid 12-digit identity number')),
      );
      return;
    }

    if (_isLoading) return;
    setState(() => _isLoading = true);

    try {
      final profile = await GuardAuthService.getProfile();
      final organizationCode =
          profile?['organizationCode']?.toString().trim() ?? '';
      if (organizationCode.isEmpty) {
        throw Exception('Organization code is missing');
      }

      final result = await GuardVisitService.scanAadhaar(
        aadhaarNumber: aadhaar,
        activity: _activity,
        organizationCode: organizationCode,
      );

      if (!mounted) return;
      final outcome = result['outcome']?.toString();

      if (outcome == 'ENTRY_FORM_REQUIRED' && _activity == 'entry') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => GuardEntryFormScreen(
              visitor: Map<String, dynamic>.from(result['visitor'] ?? {}),
              activity: 'entry',
            ),
          ),
        );
      } else if (outcome == 'SUSPICIOUS_SCAN') {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => GuardConflictScreen(
              conflictType: result['conflictType']?.toString() ?? '',
              visitor: Map<String, dynamic>.from(result['visitor'] ?? {}),
              previousActivity: Map<String, dynamic>.from(
                result['previousActivity'] ?? {},
              ),
              message: result['message']?.toString(),
              previousVisitDate: result['previousVisitDate']?.toString(),
            ),
          ),
        );
      } else if (outcome == 'ENTRY SUCCESSFULL' ||
          outcome == 'EXIT SUCCESSFULL') {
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
                  : null,
              visitDate: result['visitDate']?.toString(),
              activityTime: (isEntry ? result['entryTime'] : result['exitTime'])
                  ?.toString(),
            ),
          ),
        );
      } else {
        throw Exception(result['message'] ?? 'Unable to mark entry');
      }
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
    return Scaffold(
      backgroundColor: const Color(0xFFF2EEFF),
      body: Stack(
        children: [
          // const Positioned.fill(
          //   child: CustomPaint(painter: _AppVisitorBackgroundPainter()),
          // ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight > 42
                        ? constraints.maxHeight - 42
                        : 0,
                  ),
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
                      const SizedBox(height: 2),
                      Container(
                        width: 104,
                        height: 104,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE9E1FF),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: const Icon(
                          Icons.badge_outlined,
                          color: Color(0xFF6125D9),
                          size: 62,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'App Visitor',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF17143B),
                          fontSize: 29,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'Manual Entry / Exit (for app users)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF666579),
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 48),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x185125D5),
                              blurRadius: 16,
                              offset: Offset(0, 7),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _fieldLabel(),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _aadhaarController,
                              keyboardType: TextInputType.number,
                              maxLength: 12,
                              onSubmitted: (_) => _markEntry(),
                              decoration: InputDecoration(
                                hintText: 'Enter visitor\'s identity number',
                                hintStyle: const TextStyle(
                                  color: Color(0xFF77798B),
                                  fontSize: 16,
                                ),
                                prefixIcon: const Icon(
                                  Icons.badge_outlined,
                                  color: Color(0xFF737789),
                                  size: 25,
                                ),
                                counterText: '',
                                filled: true,
                                fillColor: Colors.white,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 16,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFD7D7E0),
                                  ),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFD7D7E0),
                                  ),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                  borderSide: const BorderSide(
                                    color: Color(0xFF7540E4),
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 28),
                            const Text(
                              'Action',
                              style: TextStyle(
                                color: Color(0xFF17143B),
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                _activityOption(
                                  value: 'entry',
                                  label: 'Entry',
                                  icon: Icons.login,
                                  accent: const Color(0xFF6829DC),
                                ),
                                const SizedBox(width: 12),
                                _activityOption(
                                  value: 'exit',
                                  label: 'Exit',
                                  icon: Icons.exit_to_app,
                                  accent: const Color(0xFFE44852),
                                ),
                              ],
                            ),
                            const SizedBox(height: 34),
                            SizedBox(
                              width: double.infinity,
                              height: 62,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF8B45F5),
                                      Color(0xFF4D16C9),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: ElevatedButton(
                                  onPressed: _isLoading ? null : _markEntry,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    foregroundColor: Colors.white,
                                    disabledBackgroundColor: Colors.transparent,
                                    shadowColor: Colors.transparent,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(
                                          width: 23,
                                          height: 23,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              _activity == 'entry'
                                                  ? 'Mark Entry'
                                                  : 'Mark Exit',
                                              style: const TextStyle(
                                                fontSize: 17,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            const Icon(
                                              Icons.arrow_forward,
                                              size: 23,
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fieldLabel() {
    return RichText(
      text: const TextSpan(
        style: TextStyle(
          color: Color(0xFF17143B),
          fontSize: 17,
          fontWeight: FontWeight.w700,
        ),
        children: [
          TextSpan(text: 'Identity Number'),
          TextSpan(
            text: ' *',
            style: TextStyle(color: Color(0xFFD92D50)),
          ),
        ],
      ),
    );
  }

  Widget _activityOption({
    required String value,
    required String label,
    required IconData icon,
    required Color accent,
  }) {
    final selected = _activity == value;
    return Expanded(
      child: InkWell(
        onTap: _isLoading ? null : () => setState(() => _activity = value),
        borderRadius: BorderRadius.circular(15),
        child: Container(
          height: 62,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: selected ? accent.withValues(alpha: 0.08) : Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: selected ? accent : const Color(0xFFE4E4EB),
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: selected ? accent : const Color(0xFF858797),
                size: 23,
              ),
              const SizedBox(width: 8),
              Icon(icon, color: accent, size: 25),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: selected ? accent : const Color(0xFF55586B),
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AppVisitorBackgroundPainter extends CustomPainter {
  const _AppVisitorBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final wave = Path()
      ..moveTo(0, size.height * 0.19)
      ..cubicTo(
        size.width * 0.22,
        size.height * 0.13,
        size.width * 0.37,
        size.height * 0.28,
        size.width * 0.59,
        size.height * 0.23,
      )
      ..cubicTo(
        size.width * 0.78,
        size.height * 0.19,
        size.width * 0.87,
        size.height * 0.15,
        size.width,
        size.height * 0.20,
      )
      ..lineTo(size.width, size.height * 0.34)
      ..cubicTo(
        size.width * 0.77,
        size.height * 0.30,
        size.width * 0.52,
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
        size.height * 0.35,
      )
      ..close();
    canvas.drawPath(wave, Paint()..color = const Color(0xFFE9E1FF));
  }

  @override
  bool shouldRepaint(covariant _AppVisitorBackgroundPainter oldDelegate) =>
      false;
}
