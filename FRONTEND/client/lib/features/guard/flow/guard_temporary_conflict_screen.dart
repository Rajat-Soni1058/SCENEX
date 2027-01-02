import 'package:client/features/guard/flow/guard_success_screen.dart';
import 'package:client/services/guard_visit_service.dart';
import 'package:flutter/material.dart';

class GuardTemporaryConflictScreen extends StatefulWidget {
  final String conflictType;
  final String identityNumber;
  final Map<String, dynamic> visitor;
  final Map<String, dynamic> previousActivity;
  final String? previousVisitId;
  final String? previousVisitDate;
  final String message;

  const GuardTemporaryConflictScreen({
    super.key,
    required this.conflictType,
    required this.identityNumber,
    required this.visitor,
    required this.previousActivity,
    required this.previousVisitId,
    required this.previousVisitDate,
    required this.message,
  });

  @override
  State<GuardTemporaryConflictScreen> createState() =>
      _GuardTemporaryConflictScreenState();
}

class _GuardTemporaryConflictScreenState
    extends State<GuardTemporaryConflictScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _ageController;
  late final TextEditingController _purposeController;
  late final TextEditingController _vehicleController;
  late String? _gender;
  DateTime? _optionalTime;
  bool _isSubmitting = false;

  bool get _isEntryConflict => widget.conflictType == 'ENT';
  bool get _isFirstExit => widget.conflictType == 'FIRST_EXIT';

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.visitor['name']?.toString() ?? '',
    );
    _emailController = TextEditingController(
      text: widget.visitor['email']?.toString() ?? '',
    );
    _phoneController = TextEditingController(
      text: widget.visitor['phoneNumber']?.toString() ?? '',
    );
    _addressController = TextEditingController(
      text: widget.visitor['address']?.toString() ?? '',
    );
    _ageController = TextEditingController(
      text: widget.visitor['age']?.toString() ?? '',
    );
    _purposeController = TextEditingController(
      text:
          widget.visitor['purpose']?.toString() ??
          widget.previousActivity['purpose']?.toString() ??
          '',
    );
    _vehicleController = TextEditingController(
      text:
          widget.visitor['vehicleNumber']?.toString() ??
          widget.previousActivity['vehicleNumber']?.toString() ??
          '',
    );
    final gender = widget.visitor['gender']?.toString();
    _gender = ['male', 'female', 'other'].contains(gender) ? gender : null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _ageController.dispose();
    _purposeController.dispose();
    _vehicleController.dispose();
    super.dispose();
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

  Future<void> _resolve() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);

    try {
      final result = _isEntryConflict
          ? await GuardVisitService.recordTemporaryEntry(
              identityNumber: widget.identityNumber,
              name: _nameController.text,
              email: _emailController.text,
              phoneNumber: _phoneController.text,
              address: _addressController.text,
              age: int.tryParse(_ageController.text.trim()),
              gender: _gender,
              purpose: _purposeController.text,
              vehicleNumber: _vehicleController.text,
              resolvePreviousVisit: true,
              previousVisitId: widget.previousVisitId,
              previousExitTime: _optionalTime,
            )
          : await GuardVisitService.recordTemporaryExit(
              identityNumber: widget.identityNumber,
              resolveExitConflict: true,
              conflictType: widget.conflictType,
              previousVisitId: widget.previousVisitId,
              name: _nameController.text,
              email: _emailController.text,
              phoneNumber: _phoneController.text,
              address: _addressController.text,
              age: int.tryParse(_ageController.text.trim()),
              gender: _gender,
              purpose: _purposeController.text,
              vehicleNumber: _vehicleController.text,
              lastEntryTime: _optionalTime,
            );

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => GuardSuccessScreen(
            activity: _isEntryConflict
                ? GuardVisitActivity.entry
                : GuardVisitActivity.exit,
            visitorName: _nameController.text.trim(),
            visitDate: result['visitDate']?.toString(),
            activityTime: _isEntryConflict
                ? null
                : result['exitTime']?.toString(),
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

  void _cancel() {
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  String? _required(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label is required';
    return null;
  }

  String? _validateAge(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final age = int.tryParse(value.trim());
    if (age == null || age < 1 || age > 120) {
      return 'Enter an age from 1 to 120';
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
    final name = widget.visitor['name']?.toString().trim() ?? '';
    final email = widget.visitor['email']?.toString().trim() ?? '';
    final phone = widget.visitor['phoneNumber']?.toString().trim() ?? '';
    final identityNumber =
        widget.visitor['identityNumber']?.toString().trim() ??
        widget.identityNumber;

    return Scaffold(
      backgroundColor: const Color(0xFFF6F5FD),
      appBar: AppBar(
        title: Text(_isEntryConflict ? 'Entry Conflict' : 'Exit Conflict'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1E8),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.conflictType == 'ENT'
                          ? 'Entry conflict'
                          : _isFirstExit
                          ? 'No previous entry found'
                          : 'Exit conflict',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(widget.message),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _card(
                title: 'Visitor Details',
                children: [
                  if (name.isNotEmpty) _detail('Name', name),
                  if (email.isNotEmpty) _detail('Email', email),
                  if (phone.isNotEmpty) _detail('Phone', phone),
                  _detail('Identity Number', identityNumber),
                ],
              ),
              if (widget.previousActivity.isNotEmpty) ...[
                const SizedBox(height: 12),
                _card(
                  title: 'Previous Activity',
                  children: [
                    _detail(
                      'Activity',
                      _isEntryConflict ? 'Entry' : 'Exit',
                    ),
                    _detail(
                      'Entry Time',
                      widget.previousActivity['entryTime'] == null
                          ? 'Not Recorded'
                          : _formatTime(
                              widget.previousActivity['entryTime'],
                            ),
                    ),
                    _detail(
                      'Exit Time',
                      widget.previousActivity['exitTime'] == null
                          ? 'Not Recorded'
                          : _formatTime(
                              widget.previousActivity['exitTime'],
                            ),
                    ),
                    if (widget.previousVisitDate != null)
                      _detail('Visit Date', widget.previousVisitDate!),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              _card(
                title: 'Conflict Resolution Details',
                children: [
                  if (!_isEntryConflict) ...[
                    _field(
                      controller: _nameController,
                      label: 'Full Name *',
                      validator: (value) => _required(value, 'Name'),
                    ),
                    _field(
                      controller: _phoneController,
                      label: 'Phone Number',
                      keyboardType: TextInputType.phone,
                    ),
                    _field(
                      controller: _emailController,
                      label: 'Email',
                      keyboardType: TextInputType.emailAddress,
                      validator: _validateEmail,
                    ),
                    _field(
                      controller: _addressController,
                      label: 'Address',
                      maxLines: 2,
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _field(
                            controller: _ageController,
                            label: 'Age',
                            keyboardType: TextInputType.number,
                            validator: _validateAge,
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
                              DropdownMenuItem(
                                value: 'male',
                                child: Text('Male'),
                              ),
                              DropdownMenuItem(
                                value: 'female',
                                child: Text('Female'),
                              ),
                              DropdownMenuItem(
                                value: 'other',
                                child: Text('Other'),
                              ),
                            ],
                            onChanged: (value) =>
                                setState(() => _gender = value),
                          ),
                        ),
                      ],
                    ),
                  ],
                  Text(
                    _isEntryConflict
                        ? 'Last Exit Time (optional)'
                        : 'Last Entry Time (optional)',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: _isSubmitting ? null : _pickOptionalTime,
                    icon: const Icon(Icons.calendar_month),
                    label: Text(
                      _optionalTime == null
                          ? 'Select date and time'
                          : _formatTime(_optionalTime),
                    ),
                  ),
                  const SizedBox(height: 12),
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
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _resolve,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5125D5),
                    foregroundColor: Colors.white,
                  ),
                  child: Text(
                    _isSubmitting
                        ? 'Submitting...'
                        : _isEntryConflict
                        ? 'Resolve and Record Entry'
                        : 'Resolve and Record Exit',
                  ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(onPressed: _cancel, child: const Text('Cancel')),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card({required String title, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }

  Widget _detail(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: Colors.black54),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(value, textAlign: TextAlign.right),
          ),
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

  static String _formatTime(dynamic value) {
    final date = DateTime.tryParse(value.toString());
    if (date == null) return value.toString();
    final local = date.toLocal();
    final hour = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.day}/${local.month}/${local.year} '
        '$hour:$minute ${local.hour < 12 ? 'AM' : 'PM'}';
  }
}
