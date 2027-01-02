import 'package:client/auth/visitor_auth/visitor_signUpScreen.dart';
import 'package:client/features/visitor/visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class VisitorPrivacyScreen extends StatelessWidget {
  const VisitorPrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: VisitorUi.theme(),
      child: Scaffold(
        appBar: AppBar(
          title: const _ScenexWordmark(color: VisitorUi.darkGreen),
          centerTitle: true,
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
            children: [
              const Text(
                'Privacy And Guidelines',
                style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              VisitorUi.roundedCard(
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _PolicySection(
                      title: 'Identification at the gate',
                      body:
                          'Please carry your Aadhaar card or another valid photo ID in physical form. The security guard may ask to see it to confirm your identity.',
                    ),
                    const _PolicySection(
                      title: 'Your visitor profile',
                      body:
                          'SCENEX stores your name, full Aadhaar number, phone number, email, age, gender, home address and usual purpose of visit. We use these details to manage your profile, issue your QR code and detect duplicate accounts.',
                    ),
                    const _PolicySection(
                      title: 'Aadhaar checks',
                      body:
                          'SCENEX checks only the format and checksum of your Aadhaar number. This does not verify ownership or constitute UIDAI authentication.',
                    ),
                    const _PolicySection(
                      title: 'Information shared during visits',
                      body:
                          'Authorised security staff at the organisation you visit may receive your profile details, including your full Aadhaar number, to check your identity.',
                    ),
                    const _PolicySection(
                      title: 'Visit records',
                      body:
                          'The organisation may record your identity details, entry and exit times, purpose of visit and vehicle number. Guards may correct missed entries or exits and flag suspicious activity.',
                    ),
                    const _PolicySection(
                      title: 'Your responsibilities',
                      body:
                          'Provide accurate details and use only your own ID and QR code. Correct any errors promptly. Deliberate impersonation may lead to account restrictions and legal action.',
                    ),
                    const _PolicySection(
                      title: 'Account deletion',
                      body:
                          'You can delete your account at any time in My Profile. Organisations you visited may retain past visit records for security and record-keeping.',
                    ),
                    const Divider(height: 28),
                    const _PolicySection(
                      title: 'Support & feedback',
                      body:
                          'To report an issue, raise a privacy concern or share feedback, email us from the Gmail address registered with your SCENEX account. Please do not include Aadhaar numbers or copies of ID documents.',
                      bottomSpacing: 12,
                    ),
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => _openSupportEmail(context),
                        borderRadius: BorderRadius.circular(10),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Icon(
                                Icons.mail_outline,
                                color: Color(0xFF3195D3),
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'scenex.support@gmail.com',
                                  style: TextStyle(
                                    color: Color(0xFF3195D3),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.open_in_new,
                                size: 18,
                                color: Color(0xFF3195D3),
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
    );
  }
}

Future<void> _openSupportEmail(BuildContext context) async {
  final emailUri = Uri(
    scheme: 'mailto',
    path: 'scenex.support@gmail.com',
    queryParameters: {'subject': 'SCENEX Support Request'},
  );

  try {
    final opened = await launchUrl(
      emailUri,
      mode: LaunchMode.externalApplication,
    );
    if (!opened) _showNoMailAppMessage(context);
  } on PlatformException {
    _showNoMailAppMessage(context);
  }
}

void _showNoMailAppMessage(BuildContext context) {
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('No suitable email app was found on this device.'),
    ),
  );
}

class VisitorConsentScreen extends StatefulWidget {
  const VisitorConsentScreen({super.key});

  @override
  State<VisitorConsentScreen> createState() => _VisitorConsentScreenState();
}

class _VisitorConsentScreenState extends State<VisitorConsentScreen> {
  bool _informationIsAccurate = false;
  bool _consentsToDataUse = false;

  void _continueToSignup() {
    if (!_informationIsAccurate || !_consentsToDataUse) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const VisitorSignupScreen(consentAccepted: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canContinue = _informationIsAccurate && _consentsToDataUse;
    return Theme(
      data: VisitorUi.theme(),
      child: Scaffold(
        appBar: AppBar(
          title: const _ScenexWordmark(color: VisitorUi.darkGreen),
          centerTitle: true,
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
                  children: [
                    const Text(
                      'Personal Information & Consent',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Review how SCENEX uses your information before you sign up.',
                      style: TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 16),
                    VisitorUi.roundedCard(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _PolicySection(
                            title: 'Your visitor profile',
                            body:
                                'SCENEX stores your name, full Aadhaar number, phone number, email, age, gender, home address and usual reason for visiting. We use these details to create your profile, issue your QR code and check for duplicate accounts.',
                          ),
                          const _PolicySection(
                            title: 'Aadhaar checks',
                            body:
                                'You need Aadhaar to sign up. SCENEX checks only the number’s format and checksum. This does not verify your identity through UIDAI or confirm that the number belongs to you.',
                          ),
                          const _PolicySection(
                            title: 'Aadhaar storage and access',
                            body:
                                'Your Aadhaar number is stored with your visitor profile. Authorised security staff at the organisation you visit may receive your full number and relevant profile details to check your identity.\n\nYou may check in at the gate without a SCENEX account or Aadhaar, subject to the organisation’s security rules.',
                          ),
                          const _PolicySection(
                            title: 'Visit records',
                            body:
                                'The organisation may record your identity details, entry and exit times, reason for visiting and vehicle number. Guards can correct missed entries or exits and flag suspicious activity.',
                          ),
                          const _PolicySection(
                            title: 'Visitor responsibilities',
                            body:
                                'Provide accurate information about yourself. Use only your own Aadhaar number, account and QR code. Keep your account secure.\n\nYou may be asked to correct any discrepancies. Deliberately providing false information or impersonating someone may lead to account restrictions and legal action.',
                          ),
                          const _PolicySection(
                            title: 'Account deletion',
                            body:
                                'You can delete your account in My Profile. If your account is blocked, contact support to request deletion. Organisations you visited may keep past visit records for security and record-keeping.',
                            bottomSpacing: 8,
                          ),
                          const Divider(height: 24),
                          const Padding(
                            padding: EdgeInsets.only(bottom: 4),
                            child: Text(
                              'Your consent',
                              style: TextStyle(
                                color: VisitorUi.darkGreen,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          CheckboxListTile(
                            value: _informationIsAccurate,
                            onChanged: (value) => setState(
                              () => _informationIsAccurate = value ?? false,
                            ),
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: const Text(
                              'I confirm that the details I provide are accurate and belong to me. I accept the visitor responsibilities above.',
                            ),
                          ),
                          CheckboxListTile(
                            value: _consentsToDataUse,
                            onChanged: (value) => setState(
                              () => _consentsToDataUse = value ?? false,
                            ),
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: const Text(
                              'I consent to SCENEX collecting, storing and using my details, including my full Aadhaar number, and sharing them with organisations I visit for the purposes described above.',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ElevatedButton(
                      onPressed: canContinue ? _continueToSignup : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: VisitorUi.green,
                        disabledBackgroundColor: const Color(0xFFD1E8DE),
                        disabledForegroundColor: const Color(0xFF718A7E),
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text(
                        'Agree & Continue',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PolicySection extends StatelessWidget {
  final String title;
  final String body;
  final double bottomSpacing;

  const _PolicySection({
    required this.title,
    required this.body,
    this.bottomSpacing = 16,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottomSpacing),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: VisitorUi.darkGreen,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            body,
            style: const TextStyle(
              color: VisitorUi.text,
              fontSize: 15,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}

class _ScenexWordmark extends StatelessWidget {
  final Color color;

  const _ScenexWordmark({required this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      'SCENEX',
      style: TextStyle(
        color: color,
        fontSize: 20,
        fontWeight: FontWeight.w500,
        letterSpacing: 5,
      ),
    );
  }
}
