import 'package:client/auth/common/common_authGate.dart';
import 'package:client/features/visitor/profile/deleteAccount.dart';
import 'package:client/features/visitor/profile/updateProfileScreen.dart';
import 'package:client/services/vistitor_auth_service.dart';
import 'package:client/features/visitor/visitor_ui.dart';
import 'package:flutter/material.dart';

class VisitorProfileScreen extends StatefulWidget {
  const VisitorProfileScreen({super.key});

  @override
  State<VisitorProfileScreen> createState() => _VisitorProfileScreenState();
}

class _VisitorProfileScreenState extends State<VisitorProfileScreen> {
  late Future<Map<String, dynamic>?> _profileFuture;

  @override
  void initState() {
    super.initState();
    _refreshProfile();
  }

  void _refreshProfile() {
    _profileFuture = AuthService.getProfile();
  }

  void _setUpdatedProfile(Map<String, dynamic> profile) {
    setState(() => _profileFuture = Future.value(profile));
  }

  Future<void> _openUpdateProfile() async {
    final profile = await _profileFuture;
    if (!mounted) return;
    if (profile == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profile data not found')));
      return;
    }

    final updatedProfile = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => VisitorUpdateProfileScreen(profile: profile),
      ),
    );
    if (!mounted || updatedProfile == null) return;

    _setUpdatedProfile(updatedProfile);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Profile updated successfully')),
    );
  }

  Future<void> _logout() async {
    await AuthService.clearAll();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const CommonAuthGate()),
      (route) => false,
    );
  }

  Future<void> _deleteAccount() async {
    final password = await showDialog<String>(
      context: context,
      builder: (_) => const DeleteAccountDialog(),
    );
    if (password == null || !mounted) return;

    try {
      await AuthService.deleteAccount(password: password);
      if (!mounted) return;
      Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: VisitorUi.theme(),
      child: Scaffold(
        appBar: AppBar(
          centerTitle: true,
          title: const Text(
            'My Profile',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          actions: [
            IconButton(
              tooltip: 'Edit Profile',
              icon: const Icon(Icons.edit_outlined, color: VisitorUi.green),
              onPressed: _openUpdateProfile,
            ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
            child: Column(
              children: [
                FutureBuilder<Map<String, dynamic>?>(
                  future: _profileFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(40),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (snapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            const Text('Unable to load your profile.'),
                            TextButton(
                              onPressed: () => setState(_refreshProfile),
                              child: const Text('Try again'),
                            ),
                          ],
                        ),
                      );
                    }

                    final profile = snapshot.data;
                    if (profile == null) {
                      return const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('Profile data not found'),
                      );
                    }
                    return _profileContent(profile);
                  },
                ),
                const SizedBox(height: 4),
                OutlinedButton.icon(
                  onPressed: _logout,
                  icon: const Icon(Icons.logout, size: 20),
                  label: const Text(
                    'Logout',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF52605A),
                    side: const BorderSide(color: Color(0xFF68736F)),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _deleteAccount,
                  icon: const Icon(Icons.delete_outline, size: 20),
                  label: const Text(
                    'Delete Account',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red.shade700,
                    side: BorderSide(color: Colors.red.shade700),
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'SCENEX',
                  style: TextStyle(
                    color: VisitorUi.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _profileContent(Map<String, dynamic> profile) {
    final name = profile['name']?.toString().trim();
    final fields = <_ProfileField>[
      _ProfileField(Icons.email_outlined, 'Email', profile['email']),
      _ProfileField(Icons.location_on_outlined, 'Address', profile['address']),
      _ProfileField(
        Icons.phone_outlined,
        'Phone Number',
        profile['phoneNumber'],
      ),
      _ProfileField(
        Icons.badge_outlined,
        'Identity Number',
        _maskIdentityNumber(profile['identityNumber']?.toString()),
      ),
      _ProfileField(Icons.calendar_month_outlined, 'Age', profile['age']),
      _ProfileField(
        Icons.transgender,
        'Gender',
        _displayGender(profile['gender']),
      ),
      _ProfileField(
        Icons.work_outline,
        'Usual Purpose of Visit',
        profile['purpose'],
      ),
    ];

    return Column(
      children: [
        Container(
          width: 82,
          height: 82,
          decoration: const BoxDecoration(
            color: Color(0xFFE5F5EC),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            _initials(name),
            style: const TextStyle(
              color: VisitorUi.darkGreen,
              fontSize: 29,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 9),
        Text(
          name == null || name.isEmpty ? 'Visitor' : name,
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 14),
        VisitorUi.roundedCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Column(
            children: [
              for (var index = 0; index < fields.length; index++)
                _profileRow(fields[index], isLast: index == fields.length - 1),
            ],
          ),
        ),
      ],
    );
  }

  Widget _profileRow(_ProfileField field, {required bool isLast}) {
    final value = field.value?.toString().trim();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            children: [
              SizedBox(
                width: 38,
                child: Icon(field.icon, color: VisitorUi.green, size: 25),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      field.label,
                      style: const TextStyle(
                        color: VisitorUi.muted,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value == null || value.isEmpty ? 'Not available' : value,
                      style: const TextStyle(
                        color: VisitorUi.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!isLast) const Divider(height: 1, indent: 46),
      ],
    );
  }

  String _initials(String? name) {
    final parts = name?.trim().split(RegExp(r'\s+')) ?? [];
    if (parts.isEmpty || parts.first.isEmpty) return 'V';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
        .toUpperCase();
  }

  String _displayGender(dynamic value) {
    final gender = value?.toString().trim();
    if (gender == null || gender.isEmpty) return 'Not available';
    return '${gender[0].toUpperCase()}${gender.substring(1)}';
  }

  String _maskIdentityNumber(String? value) {
    if (value == null) return 'Not available';
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 4) return 'Not available';
    return 'XXXX XXXX ${digits.substring(digits.length - 4)}';
  }
}

class _ProfileField {
  final IconData icon;
  final String label;
  final dynamic value;

  const _ProfileField(this.icon, this.label, this.value);
}
