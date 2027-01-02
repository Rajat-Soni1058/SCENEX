import 'package:client/features/guard/flow/guard_success_screen.dart';
import 'package:client/features/guard/flow/guard_temporary_conflict_screen.dart';
import 'package:client/services/api_client.dart';
import 'package:client/services/guard_visit_service.dart';
import 'package:flutter/material.dart';

class GuardNonAppVisitorScreen extends StatefulWidget {
  const GuardNonAppVisitorScreen({super.key});

  @override
  State<GuardNonAppVisitorScreen> createState() =>
      _GuardNonAppVisitorScreenState();
}

class _GuardNonAppVisitorScreenState extends State<GuardNonAppVisitorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identityController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _ageController = TextEditingController();
  final _addressController = TextEditingController();
  final _purposeController = TextEditingController();
  final _vehicleController = TextEditingController();
  bool _isEntry = true;
  bool _isSubmitting = false;
  bool _showEntryDetails = false;
  String? _gender;

  @override
  void dispose() {
    _identityController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _ageController.dispose();
    _addressController.dispose();
    _purposeController.dispose();
    _vehicleController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    try {
      final result = _isEntry
          ? await GuardVisitService.recordTemporaryEntry(
              identityNumber: _identityController.text,
              name: _nameController.text,
              email: _emailController.text,
              phoneNumber: _phoneController.text,
              address: _addressController.text,
              age: int.tryParse(_ageController.text.trim()),
              gender: _gender,
              purpose: _purposeController.text,
              vehicleNumber: _vehicleController.text,
            )
          : await GuardVisitService.recordTemporaryExit(
              identityNumber: _identityController.text,
            );

      if (!mounted) return;
      _showSuccess(result);
    } on ApiConflictException catch (error) {
      if (!mounted) return;
      if (error.response['conflict'] != true) {
        _showError(error);
        return;
      }

      final conflictType = error.response['conflictType']?.toString();
      if (!['ENT', 'EXT', 'FIRST_EXIT'].contains(conflictType) ||
          (_isEntry && conflictType != 'ENT') ||
          (!_isEntry && conflictType == 'ENT')) {
        _showError(
          const ApiException('The server returned an unsupported visit conflict.'),
        );
        return;
      }

      final previousVisitId = error.response['previousVisitId']?.toString();
      if (conflictType != 'FIRST_EXIT' &&
          (previousVisitId == null || previousVisitId.trim().isEmpty)) {
        _showError(
          const ApiException('The conflict response is missing visit details.'),
        );
        return;
      }

      final responseVisitor = _map(error.response['visitor']) ?? {};
      if (_isEntry) {
        responseVisitor.addAll({
          'name': _nameController.text.trim(),
          'email': _emailController.text.trim(),
          'phoneNumber': _phoneController.text.trim(),
          'address': _addressController.text.trim(),
          'age': int.tryParse(_ageController.text.trim()),
          'gender': _gender,
          'identityNumber': _identityController.text.trim(),
          'purpose': _purposeController.text.trim(),
          'vehicleNumber': _vehicleController.text.trim(),
        });
      }

      await Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => GuardTemporaryConflictScreen(
            conflictType: conflictType!,
            identityNumber: _identityController.text.trim(),
            visitor: responseVisitor,
            previousActivity: _map(error.response['previousActivity']) ?? {},
            previousVisitId: previousVisitId,
            previousVisitDate: error.response['previousVisitDate']?.toString(),
            message: error.message,
          ),
        ),
      );
    } catch (error) {
      if (mounted) _showError(error);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _continue() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;
    if (_isEntry) {
      setState(() => _showEntryDetails = true);
      return;
    }
    await _submit();
  }

  void _showSuccess(Map<String, dynamic> result) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => GuardSuccessScreen(
          activity: _isEntry
              ? GuardVisitActivity.entry
              : GuardVisitActivity.exit,
          visitorName: _isEntry ? _nameController.text.trim() : null,
          visitDate: result['visitDate']?.toString(),
          activityTime: _isEntry ? null : result['exitTime']?.toString(),
        ),
      ),
    );
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(error.toString()),
        backgroundColor: Colors.red,
      ),
    );
  }

  static Map<String, dynamic>? _map(dynamic value) {
    if (value is! Map) return null;
    return Map<String, dynamic>.from(value);
  }

  String? _required(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label is required';
    return null;
  }

  String? _validateIdentity(String? value) {
    final requiredError = _required(value, 'Identity number');
    if (requiredError != null) return requiredError;
    if (!RegExp(r'^\d{12}$').hasMatch(value!.trim())) {
      return 'Enter a valid 12-digit identity number';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    final requiredError = _required(value, 'Phone number');
    if (requiredError != null) return requiredError;
    if (!RegExp(r'^\d{10}$').hasMatch(value!.trim())) {
      return 'Enter a 10-digit phone number';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F0FF),
      body: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: _NonAppVisitorBackgroundPainter()),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => Form(
                key: _formKey,
                child: SingleChildScrollView(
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
                              onPressed: _isSubmitting
                                  ? null
                                  : () {
                                      if (_showEntryDetails) {
                                        setState(
                                          () => _showEntryDetails = false,
                                        );
                                      } else {
                                        Navigator.maybePop(context);
                                      }
                                    },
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
                          child: Icon(
                            _showEntryDetails
                                ? Icons.badge_outlined
                                : Icons.people_alt_outlined,
                            color: const Color(0xFF6125D9),
                            size: 62,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _showEntryDetails
                              ? 'Visitor Details'
                              : 'Non-App Visitor',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFF17143B),
                            fontSize: 29,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _showEntryDetails
                              ? 'Enter visitor information to record entry'
                              : 'Manual Entry / Exit (with identity number)',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFF666579),
                            fontSize: 17,
                          ),
                        ),
                        SizedBox(height: _showEntryDetails ? 24 : 48),
                        if (_showEntryDetails)
                          _buildEntryDetails()
                        else
                          _buildVisitorActionCard(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVisitorActionCard() {
    return Container(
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
          TextFormField(
            controller: _identityController,
            keyboardType: TextInputType.number,
            maxLength: 12,
            validator: _validateIdentity,
            onFieldSubmitted: (_) => _continue(),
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
                borderSide: const BorderSide(color: Color(0xFFD7D7E0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFD7D7E0)),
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
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Action',
              style: TextStyle(
                color: Color(0xFF17143B),
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _activityOption(
                isEntry: true,
                label: 'Entry',
                icon: Icons.login,
                accent: const Color(0xFF6829DC),
              ),
              const SizedBox(width: 12),
              _activityOption(
                isEntry: false,
                label: 'Exit',
                icon: Icons.exit_to_app,
                accent: const Color(0xFFE44852),
              ),
            ],
          ),
          const SizedBox(height: 34),
          _primaryButton(
            label: _isEntry ? 'Mark Entry' : 'Mark Exit',
            onPressed: _isSubmitting ? null : _continue,
          ),
        ],
      ),
    );
  }

  Widget _buildEntryDetails() {
    return Column(
      children: [
        _section(
          title: 'Visitor Details',
          children: [
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F5FC),
                border: Border.all(color: const Color(0xFFE4E1EC)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Identity Number: ${_identityController.text.trim()}',
                style: const TextStyle(
                  color: Color(0xFF55586B),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            _field(
              controller: _nameController,
              label: 'Full Name *',
              validator: (value) => _required(value, 'Name'),
            ),
            _field(
              controller: _phoneController,
              label: 'Phone Number *',
              keyboardType: TextInputType.phone,
              validator: _validatePhone,
            ),
            _field(
              controller: _emailController,
              label: 'Email',
              keyboardType: TextInputType.emailAddress,
              validator: _validateEmail,
            ),
            Row(
              children: [
                Expanded(
                  child: _field(
                    controller: _ageController,
                    label: 'Age',
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return null;
                      final age = int.tryParse(value.trim());
                      if (age == null || age < 1 || age > 120) {
                        return 'Enter age 1-120';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _gender,
                    decoration: const InputDecoration(
                      labelText: 'Gender',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'male', child: Text('Male')),
                      DropdownMenuItem(value: 'female', child: Text('Female')),
                      DropdownMenuItem(value: 'other', child: Text('Other')),
                    ],
                    onChanged: (value) => setState(() => _gender = value),
                  ),
                ),
              ],
            ),
            _field(
              controller: _addressController,
              label: 'Address',
              maxLines: 2,
            ),
          ],
        ),
        const SizedBox(height: 12),
        _section(
          title: 'Entry Details',
          children: [
            _field(
              controller: _purposeController,
              label: 'Purpose of Visit',
              maxLength: 200,
            ),
            _field(
              controller: _vehicleController,
              label: 'Vehicle Number',
              maxLength: 40,
              capitalization: TextCapitalization.characters,
            ),
          ],
        ),
        const SizedBox(height: 20),
        _primaryButton(
          label: 'Record Entry',
          onPressed: _isSubmitting ? null : _submit,
        ),
      ],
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
    required bool isEntry,
    required String label,
    required IconData icon,
    required Color accent,
  }) {
    final selected = _isEntry == isEntry;
    return Expanded(
      child: InkWell(
        onTap: _isSubmitting
            ? null
            : () => setState(() => _isEntry = isEntry),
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

  Widget _primaryButton({
    required String label,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 62,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF8B45F5), Color(0xFF4D16C9)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 23,
                  height: 23,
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
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Icon(Icons.arrow_forward, size: 23),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _section({required String title, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    int maxLines = 1,
    int? maxLength,
    TextCapitalization capitalization = TextCapitalization.none,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: validator,
        maxLines: maxLines,
        maxLength: maxLength,
        textCapitalization: capitalization,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          isDense: true,
        ),
      ),
    );
  }
}

class _NonAppVisitorBackgroundPainter extends CustomPainter {
  const _NonAppVisitorBackgroundPainter();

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
  bool shouldRepaint(covariant _NonAppVisitorBackgroundPainter oldDelegate) =>
      false;
}
