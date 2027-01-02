import 'package:client/services/vistitor_auth_service.dart';
import 'package:flutter/material.dart';
import 'package:client/auth/common/role_selection_screen.dart';
import 'package:client/features/guard/home/guardHome.dart';
import 'package:client/features/visitor/home/homeScreen.dart';
import 'package:client/services/common_auth_service.dart';

class CommonAuthGate extends StatefulWidget {
  const CommonAuthGate({super.key});

  @override
  State<CommonAuthGate> createState() => _CommonAuthGateState();
}

class _CommonAuthGateState extends State<CommonAuthGate> {
  late Future<String?> _roleFuture;
  late Future<String?> _visitorTokenFuture;

  @override
  void initState() {
    super.initState();
    _loadSession();
  }

  void _loadSession() {
    _roleFuture = CommonAuthService.getActiveRole();
    _visitorTokenFuture = AuthService.getToken();
  }

  void _retry() {
    setState(_loadSession);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _roleFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(body: _SessionError(onRetry: _retry));
        }

        if (snapshot.data == 'guard') {
          return const GuardhomeScreen();
        }

        if (snapshot.data == 'visitor') {
          return FutureBuilder<String?>(
            future: _visitorTokenFuture,
            builder: (context, tokenSnapshot) {
              if (tokenSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }

              if (tokenSnapshot.hasError) {
                return Scaffold(body: _SessionError(onRetry: _retry));
              }

              if (tokenSnapshot.data == null || tokenSnapshot.data!.isEmpty) {
                return const RoleSelectionScreen();
              }

              return VisitorHomescreen(token: tokenSnapshot.data!);
            },
          );
        }

        return const RoleSelectionScreen();
      },
    );
  }
}

class _SessionError extends StatelessWidget {
  final VoidCallback onRetry;

  const _SessionError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Unable to check login status.'),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
