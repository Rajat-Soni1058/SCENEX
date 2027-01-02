import 'dart:async';
import 'dart:math';

import 'package:client/features/visitor/profile/profileScreen.dart';
import 'package:client/features/visitor/visitor_privacy_screen.dart';
import 'package:client/providers/visit_provider.dart';
import 'package:client/services/QRservice.dart';
import 'package:client/services/vistitor_auth_service.dart';
import 'package:client/features/visitor/visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

class VisitorHomescreen extends ConsumerStatefulWidget {
  final String token;

  const VisitorHomescreen({super.key, required this.token});

  @override
  ConsumerState<VisitorHomescreen> createState() => _HomescreenState();
}

class _HomescreenState extends ConsumerState<VisitorHomescreen>
    with WidgetsBindingObserver {
  static const _qrValidity = Duration(minutes: 3);
  static const _qrBlue = Color(0xFF1976D2);

  late int _nonce;
  Timer? _countdownTimer;
  Timer? _greetingTimer;
  DateTime? _expiresAt;
  Duration _remaining = Duration.zero;
  String? _qrData;
  String? _qrError;
  String _visitorName = 'Visitor';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ref.read(visitProvider.notifier).state = null;
    _nonce = Random.secure().nextInt(1 << 32);
    _greetingTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
    _loadVisitorName();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer?.cancel();
    _greetingTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _updateCountdown();
  }

  void _selectMode(int entry) {
    setState(() => _createQr(entry));
  }

  void _createQr(int entry) {
    final now = DateTime.now();
    _countdownTimer?.cancel();
    _nonce = Random.secure().nextInt(1 << 32);
    _expiresAt = now.add(_qrValidity);
    _remaining = _qrValidity;
    _qrError = null;
    ref.read(visitProvider.notifier).state = entry;
    _countdownTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _updateCountdown(),
    );

    try {
      _qrData = Qrservice.generateQrData(widget.token, entry, _nonce, now);
    } on FormatException catch (error) {
      _qrData = null;
      _qrError = error.message;
    }
  }

  void _hideQr() {
    if (_qrData == null) return;
    setState(() => _qrData = null);
  }

  void _updateCountdown() {
    final expiresAt = _expiresAt;
    if (!mounted || expiresAt == null) return;

    final remaining = expiresAt.difference(DateTime.now());
    if (remaining <= Duration.zero) {
      _countdownTimer?.cancel();
      setState(() {
        _countdownTimer = null;
        _expiresAt = null;
        _remaining = Duration.zero;
        _qrData = null;
        _qrError = null;
        ref.read(visitProvider.notifier).state = null;
      });
      return;
    }

    setState(() => _remaining = remaining);
  }

  Future<void> _loadVisitorName() async {
    final name = await AuthService.storage.read(key: 'visitorName');
    if (!mounted) return;
    setState(() {
      _visitorName = name != null && name.trim().isNotEmpty ? name : 'Visitor';
    });
  }

  Future<void> _openProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const VisitorProfileScreen()),
    );
    await _loadVisitorName();
  }

  Future<void> _openPrivacy() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const VisitorPrivacyScreen()),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  String _formatRemaining() {
    final minutes = _remaining.inMinutes.remainder(60).toString().padLeft(
      2,
      '0',
    );
    final seconds = _remaining.inSeconds.remainder(60).toString().padLeft(
      2,
      '0',
    );
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final selectedEntry = ref.watch(visitProvider);
    final qrSize = min(250.0, MediaQuery.sizeOf(context).width - 100);

    return Theme(
      data: VisitorUi.theme(),
      child: Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Material(
                      color: const Color(0xFFE5F5EC),
                      shape: const CircleBorder(
                        side: BorderSide(color: Colors.black, width: 1.2),
                      ),
                      child: IconButton(
                        tooltip: 'My Profile',
                        onPressed: _openProfile,
                        icon: const Icon(
                          Icons.person_outline,
                          color: VisitorUi.text,
                          size: 28,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _visitorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const Text(
                      'SCENEX',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 4,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  '${_greeting()}, $_visitorName 👋',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w500,
                    color: VisitorUi.text,
                  ),
                ),
                const SizedBox(height: 18),
                VisitorUi.roundedCard(
                  padding: const EdgeInsets.fromLTRB(16, 22, 16, 16),
                  child: Column(
                    children: [
                      const Text(
                        'Show this QR at the Gate',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 18),
                      if (_qrError != null)
                        SizedBox(
                          height: qrSize,
                          child: Center(
                            child: Text(
                              'Unable to generate QR code: $_qrError',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: Colors.red),
                            ),
                          ),
                        )
                      else if (_qrData case final String qrData)
                        QrImageView(
                          data: qrData,
                          size: qrSize,
                          backgroundColor: Colors.white,
                        )
                      else
                        SizedBox(
                          height: qrSize,
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.qr_code_2,
                                  size: 76,
                                  color: Color(0xFFB9C7C1),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  selectedEntry == null
                                      ? 'Select Entry or Exit to generate your QR'
                                      : 'QR hidden. Select Entry or Exit to show a new QR',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: VisitorUi.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: _VisitModeButton(
                              title: 'Entry',
                              icon: Icons.login,
                              selected: selectedEntry == 1,
                              onTap: () => _selectMode(1),
                            ),
                          ),
                          Expanded(
                            child: _VisitModeButton(
                              title: 'Exit',
                              icon: Icons.logout,
                              selected: selectedEntry == 0,
                              onTap: () => _selectMode(0),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Icon(
                            selectedEntry != null && _qrData == null
                                ? Icons.visibility_off_outlined
                                : Icons.access_time,
                            color: _qrData == null
                                ? VisitorUi.text
                                : _qrBlue,
                            size: 27,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _qrData == null
                                ? Text(
                                    selectedEntry == null
                                        ? 'QR not active'
                                        : 'QR hidden',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  )
                                : Text.rich(
                                    TextSpan(
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: VisitorUi.text,
                                      ),
                                      children: [
                                        const TextSpan(text: 'Expires in '),
                                        TextSpan(
                                          text: _formatRemaining(),
                                          style: const TextStyle(
                                            color: _qrBlue,
                                            fontSize: 19,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                          ),
                          if (_qrData != null)
                            TextButton.icon(
                              onPressed: _hideQr,
                              style: TextButton.styleFrom(
                                foregroundColor: _qrBlue,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                              ),
                              icon: const SizedBox(
                                width: 25,
                                height: 25,
                                child: Stack(
                                  children: [
                                    Icon(
                                      Icons.qr_code_2,
                                      size: 23,
                                      color: _qrBlue,
                                    ),
                                    Positioned(
                                      right: 0,
                                      bottom: 0,
                                      child: Icon(
                                        Icons.visibility_off,
                                        size: 13,
                                        color: _qrBlue,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              label: const Text(
                                'Hide QR',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _openPrivacy,
                    borderRadius: BorderRadius.circular(20),
                    child: VisitorUi.roundedCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.verified_user_outlined,
                            color: VisitorUi.green,
                            size: 32,
                          ),
                          SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Privacy And Guidelines',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(height: 3),
                                Text(
                                  'What we collect and share',
                                  style: TextStyle(
                                    color: VisitorUi.muted,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(Icons.chevron_right, size: 28),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VisitModeButton extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _VisitModeButton({
    required this.title,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final background = selected ? VisitorUi.green : const Color(0xFFF0F3F2);
    final foreground = selected ? Colors.white : Colors.black;
    return Material(
      color: background,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 15),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: foreground, size: 24),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: foreground,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
