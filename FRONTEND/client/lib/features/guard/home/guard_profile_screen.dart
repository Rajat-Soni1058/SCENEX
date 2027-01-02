import 'package:client/auth/common/common_authGate.dart';
import 'package:client/features/guard/home/guard_edit_profile_screen.dart';
import 'package:client/features/guard/home/guard_organization_setup_screen.dart';
import 'package:client/services/common_auth_service.dart';
import 'package:client/services/guard_auth_service.dart';
import 'package:flutter/material.dart';

class GuardProfileScreen extends StatefulWidget {
  const GuardProfileScreen({super.key});

  @override
  State<GuardProfileScreen> createState() => _GuardProfileScreenState();
}

class _GuardProfileScreenState extends State<GuardProfileScreen> {
  late Future<Map<String, dynamic>?> _profileFuture;

  @override
  void initState() {
    super.initState();
    _profileFuture = GuardAuthService.getProfile();
  }

  Future<void> _openEditProfile() async {
    try {
      final profile = await _profileFuture;
      if (!mounted) return;
      if (profile == null) {
        _showMessage('Guard profile is unavailable.');
        return;
      }

      final updatedProfile = await Navigator.push<Map<String, dynamic>>(
        context,
        MaterialPageRoute(
          builder: (_) => GuardEditProfileScreen(profile: profile),
        ),
      );
      if (!mounted || updatedProfile == null) return;
      setState(() {
        _profileFuture = Future.value(updatedProfile);
      });
    } catch (error) {
      if (mounted) _showMessage(error.toString(), isError: true);
    }
  }

  Future<void> _connectOrganization() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const GuardOrganizationSetupScreen()),
    );
    if (updated == true && mounted) {
      setState(() {
        _profileFuture = GuardAuthService.getProfile();
      });
    }
  }

  Future<void> _logout() async {
    await CommonAuthService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const CommonAuthGate()),
      (_) => false,
    );
  }

  Future<void> _deleteAccount() async {
    final password = await showDialog<String>(
      context: context,
      builder: (_) => const _GuardDeleteAccountDialog(),
    );
    if (password == null || !mounted) return;

    try {
      await GuardAuthService.deleteAccount(currentPassword: password);
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const CommonAuthGate()),
        (_) => false,
      );
    } catch (error) {
      if (mounted) _showMessage(error.toString(), isError: true);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : null,
      ),
    );
  }

  Future<void> _refreshProfileFromServer() async {
    try {
      final profile = await GuardAuthService.refreshProfile();
      if (!mounted) return;
      setState(() {
        _profileFuture = Future.value(profile);
      });
    } catch (error) {
      if (mounted) _showMessage(error.toString(), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3EFFF),
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.maybePop(context),
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back',
        ),
        centerTitle: true,
        title: const Text(
          'My Profile',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            onPressed: _openEditProfile,
            tooltip: 'Edit Profile',
            icon: const Icon(Icons.edit_outlined, color: Color(0xFF6728D9)),
          ),
        ],
        backgroundColor: const Color(0xFFEDE7FC),
        foregroundColor: const Color(0xFF17143B),
        elevation: 0,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refreshProfileFromServer,
          child: FutureBuilder<Map<String, dynamic>?>(
            future: _profileFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: const [
                    SizedBox(
                      height: 320,
                      child: Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF6728D9),
                        ),
                      ),
                    ),
                  ],
                );
              }
              if (snapshot.hasError || snapshot.data == null) {
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    SizedBox(
                      height: 320,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            snapshot.error?.toString() ??
                                'Guard profile is unavailable. Pull down to refresh.',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }

              return _profileContent(snapshot.data!);
            },
          ),
        ),
      ),
    );
  }

  Widget _profileContent(Map<String, dynamic> profile) {
    final name = profile['name']?.toString().trim() ?? '';
    final organizationCode =
        profile['organizationCode']?.toString().trim() ?? '';
    final fields = <_GuardProfileField>[
      _GuardProfileField(
        Icons.email_outlined,
        'Email',
        _display(profile['email']),
      ),
      _GuardProfileField(
        Icons.location_on_outlined,
        'Address',
        _display(profile['address']),
      ),
      _GuardProfileField(
        Icons.phone_outlined,
        'Phone Number',
        _display(profile['phoneNumber']),
      ),
      _GuardProfileField(
        Icons.calendar_month_outlined,
        'Age',
        _display(profile['age']),
      ),
      _GuardProfileField(
        Icons.transgender,
        'Gender',
        _displayGender(profile['gender']),
      ),
      _GuardProfileField(
        Icons.badge_outlined,
        'Employee ID',
        _display(profile['employeeId'], fallback: 'Not assigned'),
      ),
      _GuardProfileField(
        Icons.business_outlined,
        'Organization Code',
        _display(organizationCode, fallback: 'Not linked'),
        onTap: organizationCode.isEmpty ? _connectOrganization : null,
      ),
    ];

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
      children: [
        Column(
          children: [
            Container(
              width: 82,
              height: 82,
              decoration: const BoxDecoration(
                color: Color(0xFFE9E1FF),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                _initial(name),
                style: const TextStyle(
                  color: Color(0xFF4A168B),
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              name.isEmpty ? 'Guard' : name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF111111),
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Container(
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
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Column(
              children: [
                for (var index = 0; index < fields.length; index++)
                  _profileRow(
                    fields[index],
                    isLast: index == fields.length - 1,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: _logout,
          icon: const Icon(Icons.logout, size: 23),
          label: const Text(
            'Logout',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF38383D),
            side: const BorderSide(color: Color(0xFF38383D)),
            minimumSize: const Size.fromHeight(56),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _deleteAccount,
          icon: const Icon(Icons.delete_outline, size: 23),
          label: const Text(
            'Delete Account',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFFC52228),
            side: const BorderSide(color: Color(0xFFC52228)),
            minimumSize: const Size.fromHeight(56),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'S C E N E X',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Color(0xFF111111),
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 3,
          ),
        ),
      ],
    );
  }

  Widget _profileRow(_GuardProfileField field, {required bool isLast}) {
    final row = Padding(
      padding: const EdgeInsets.fromLTRB(18, 9, 16, 9),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Icon(field.icon, color: const Color(0xFF6728D9), size: 27),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  field.label,
                  style: const TextStyle(
                    color: Color(0xFF777777),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  field.value,
                  style: const TextStyle(
                    color: Color(0xFF111111),
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return Column(
      children: [
        if (field.onTap == null)
          row
        else
          InkWell(onTap: field.onTap, child: row),
        if (!isLast)
          const Divider(
            height: 1,
            indent: 68,
            endIndent: 16,
            color: Color(0xFFD8D8D8),
          ),
      ],
    );
  }

  String _display(dynamic value, {String fallback = 'Not available'}) {
    final text = value?.toString().trim() ?? '';
    return text.isEmpty ? fallback : text;
  }

  String _displayGender(dynamic value) {
    final gender = value?.toString().trim() ?? '';
    if (gender.isEmpty) return 'Not available';
    return '${gender[0].toUpperCase()}${gender.substring(1).toLowerCase()}';
  }

  String _initial(String name) =>
      name.isEmpty ? 'G' : name.substring(0, 1).toUpperCase();
}

class _GuardProfileField {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  const _GuardProfileField(this.icon, this.label, this.value, {this.onTap});
}

class _GuardDeleteAccountDialog extends StatefulWidget {
  const _GuardDeleteAccountDialog();

  @override
  State<_GuardDeleteAccountDialog> createState() =>
      _GuardDeleteAccountDialogState();
}

class _GuardDeleteAccountDialogState extends State<_GuardDeleteAccountDialog> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Delete Account'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This action is permanent. Enter your current password '
              'to confirm account deletion.',
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Current password',
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword ? Icons.visibility_off : Icons.visibility,
                  ),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Enter your current password';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(context, _passwordController.text);
          },
          style: TextButton.styleFrom(foregroundColor: Color(0xFFC52228)),
          child: const Text('Delete permanently'),
        ),
      ],
    );
  }
}
