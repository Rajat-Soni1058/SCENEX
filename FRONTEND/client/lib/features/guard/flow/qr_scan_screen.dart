import 'dart:convert';

import 'package:client/features/guard/flow/guard_conflict_screen.dart';
import 'package:client/features/guard/flow/guard_entry_form_screen.dart';
import 'package:client/features/guard/flow/guard_success_screen.dart';
import 'package:client/services/guard_auth_service.dart';
import 'package:client/services/guard_visit_service.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

class QrScanScreen extends StatefulWidget {
  const QrScanScreen({super.key});

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  final MobileScannerController _controller = MobileScannerController();
  bool _isProcessing = false;
  String? _activity;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleQr(String rawValue) async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    try {
      await _controller.stop();
      final decodedPayload = jsonDecode(rawValue);
      if (decodedPayload is! Map<String, dynamic>) {
        throw Exception('Invalid visitor QR');
      }
      final payload = decodedPayload;
      final activity = _activityFromPayload(payload);
      if (mounted) setState(() => _activity = activity);
      final visitorId =
          payload['uid']?.toString() ?? payload['visitorId']?.toString();
      if (visitorId == null || visitorId.isEmpty) {
        throw Exception('Invalid visitor QR');
      }

      int timestamp = 0;
      if (payload['timestamp'] is int) {
        timestamp = payload['timestamp'] as int;
      } else if (payload['timestamp'] is num) {
        timestamp = (payload['timestamp'] as num).toInt();
      } else if (payload['dateTime'] != null) {
        timestamp =
            DateTime.tryParse(
              payload['dateTime'].toString(),
            )?.millisecondsSinceEpoch ??
            0;
      }
      if (timestamp == 0) {
        throw Exception(
          'This QR code is invalid. Ask the visitor to refresh it.',
        );
      }

      final qrAge = DateTime.now().millisecondsSinceEpoch - timestamp;
      if (qrAge > const Duration(minutes: 3).inMilliseconds ||
          qrAge < -const Duration(minutes: 3).inMilliseconds) {
        throw Exception(
          'This QR code has expired. Ask the visitor to refresh it.',
        );
      }

      final profile = await GuardAuthService.getProfile();
      final organizationCode =
          profile?['organizationCode']?.toString().trim() ?? '';
      if (organizationCode.isEmpty) {
        throw Exception('Organization code is missing');
      }

      final result = await GuardVisitService.scanQr(
        visitorId: visitorId,
        activity: activity,
        organizationCode: organizationCode,
        timestamp: timestamp,
      );

      if (!mounted) return;
      await _openResult(result);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is FormatException
                ? 'Invalid visitor QR. Scan a valid visitor QR code.'
                : e.toString().replaceFirst('Exception: ', ''),
          ),
          backgroundColor: Colors.red,
        ),
      );
      setState(() => _isProcessing = false);
      await _controller.start();
    }
  }

  String _activityFromPayload(Map<String, dynamic> payload) {
    final activity = payload['activity']?.toString().trim().toLowerCase();
    if (activity == 'entry') return 'entry';
    if (activity == 'exit') return 'exit';

    final entry = payload['entry'];
    if (entry == 1 || entry == '1' || entry == true) return 'entry';

    final exit = payload['exit'];
    if (exit == 1 || exit == '1' || exit == true) return 'exit';

    if (entry == 0 || entry == '0' || entry == false) return 'exit';

    throw const FormatException('Visitor QR does not specify entry or exit.');
  }

  Future<void> _openResult(Map<String, dynamic> result) async {
    final outcome = result['outcome']?.toString();
    if (outcome == 'ENTRY_FORM_REQUIRED') {
      await Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => GuardEntryFormScreen(
            visitor: Map<String, dynamic>.from(result['visitor'] ?? {}),
            activity: 'entry',
          ),
        ),
      );
    } else if (outcome == 'SUSPICIOUS_SCAN') {
      await Navigator.pushReplacement(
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
            allowSuspicious: [
              'ENT',
              'EXT',
            ].contains(result['conflictType']?.toString()),
          ),
        ),
      );
    } else if (outcome == 'EXIT SUCCESSFULL') {
      await Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => GuardSuccessScreen(
            activity: GuardVisitActivity.exit,
            visitorName: result['visitor'] is Map
                ? result['visitor']['name']?.toString()
                : null,
            visitDate: result['visitDate']?.toString(),
            activityTime: result['exitTime']?.toString(),
          ),
        ),
      );
    } else {
      throw Exception(result['message'] ?? 'Unable to process QR');
    }
  }

  @override
  Widget build(BuildContext context) {
    final activity = _activity;
    final title = activity == null
        ? 'Scan Visitor QR'
        : activity == 'entry'
        ? 'Scanning for Entry'
        : 'Scanning for Exit';

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: (capture) {
              final barcode = capture.barcodes.isEmpty
                  ? null
                  : capture.barcodes.first;
              final value = barcode?.rawValue;
              if (value != null) _handleQr(value);
            },
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              margin: const EdgeInsets.fromLTRB(20, 0, 20, 40),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                _isProcessing
                    ? 'Processing QR...'
                    : 'Point the camera at the visitor QR code',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
