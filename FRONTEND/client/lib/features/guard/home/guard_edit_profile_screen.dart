import 'package:client/services/api_client.dart';
import 'package:client/services/guard_auth_service.dart';
import 'package:flutter/material.dart';

class GuardEditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> profile;

  const GuardEditProfileScreen({super.key, required this.profile});

  @override
  State<GuardEditProfileScreen> createState() => _GuardEditProfileScreenState();
}

class _GuardEditProfileScreenState extends State<GuardEditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _ageController;
  late final TextEditingController _employeeIdController;
  bool _isSaving = false;
  String? _gender;

  @override
  void initState() {
    super.initState();
    final profile = widget.profile;
    _nameController = TextEditingController(text: _value(profile['name']));
    _emailController = TextEditingController(text: _value(profile['email']));
    _phoneController = TextEditingController(
      text: _value(profile['phoneNumber']),
    );
    _addressController = TextEditingController(
      text: _value(profile['address']),
    );
    _ageController = TextEditingController(text: _value(profile['age']));
    final employeeId = _value(profile['employeeId']).trim();
    _employeeIdController = TextEditingController(
      text: employeeId.isEmpty ? 'Not assigned' : employeeId,
    );
    final savedGender = _value(profile['gender']).toLowerCase();
    _gender = ['male', 'female', 'other'].contains(savedGender)
        ? savedGender
        : null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _ageController.dispose();
    _employeeIdController.dispose();
    super.dispose();
  }

  String _value(dynamic value) => value?.toString() ?? '';

  String? _required(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label is required';
    return null;
  }

  Future<void> _saveProfile() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final updates = <String, dynamic>{
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'phoneNumber': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        'age': _ageController.text.trim().isEmpty
            ? null
            : int.parse(_ageController.text.trim()),
        if (_gender != null) 'gender': _gender,
      };
      await GuardAuthService.updateProfile(updates: updates);
      final updatedProfile = await GuardAuthService.getProfile();
      if (!mounted) return;
      if (updatedProfile == null) {
        throw const ApiException('Updated guard profile was not returned.');
      }
      Navigator.pop(context, updatedProfile);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString()),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = _nameController.text.trim();
    return Scaffold(
      backgroundColor: const Color(0xFFF3EFFF),
      appBar: AppBar(
        centerTitle: true,
        title: const Text(
          'Edit Profile',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: const Color(0xFFEDE7FC),
        foregroundColor: const Color(0xFF17143B),
        elevation: 0,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            children: [
              Column(
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE9E1FF),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      name.isEmpty ? 'G' : name[0].toUpperCase(),
                      style: const TextStyle(
                        color: Color(0xFF4A168B),
                        fontSize: 31,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Update your guard details',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF666579),
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x12000000),
                      blurRadius: 16,
                      offset: Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _field(
                      controller: _nameController,
                      label: 'Full Name',
                      icon: Icons.person_outline,
                      validator: (value) => _required(value, 'Name'),
                    ),
                    _field(
                      controller: _emailController,
                      label: 'Email',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        final requiredError = _required(value, 'Email');
                        if (requiredError != null) return requiredError;
                        if (!RegExp(
                          r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                        ).hasMatch(value!.trim())) {
                          return 'Enter a valid email address';
                        }
                        return null;
                      },
                    ),
                    _field(
                      controller: _addressController,
                      label: 'Address',
                      icon: Icons.location_on_outlined,
                      validator: (value) => _required(value, 'Address'),
                    ),
                    _field(
                      controller: _phoneController,
                      label: 'Phone Number',
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      validator: (value) => _required(value, 'Phone number'),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: _field(
                            controller: _ageController,
                            label: 'Age',
                            icon: Icons.calendar_month_outlined,
                            keyboardType: TextInputType.number,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return null;
                              }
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
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: DropdownButtonFormField<String>(
                              value: _gender,
                              decoration: const InputDecoration(
                                labelText: 'Gender',
                                prefixIcon: Icon(
                                  Icons.transgender,
                                  color: Color(0xFF6728D9),
                                ),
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
                              onChanged: _isSaving
                                  ? null
                                  : (value) =>
                                        setState(() => _gender = value),
                            ),
                          ),
                        ),
                      ],
                    ),
                    _field(
                      controller: _employeeIdController,
                      label: 'Employee ID',
                      icon: Icons.badge_outlined,
                      readOnly: true,
                      helperText: 'Employee ID cannot be changed here.',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 56,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF8B45F5), Color(0xFF4D16C9)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveProfile,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.save_outlined),
                              SizedBox(width: 9),
                              Text(
                                'Save Changes',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
    bool readOnly = false,
    String? helperText,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: validator,
        readOnly: readOnly,
        decoration: InputDecoration(
          labelText: label,
          helperText: helperText,
          prefixIcon: Icon(icon, color: const Color(0xFF6728D9)),
          filled: true,
          fillColor: readOnly
              ? const Color(0xFFF1EFF5)
              : const Color(0xFFFAF9FE),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE1DDEB)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFE1DDEB)),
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
    );
  }
}
