import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import 'splash_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AuthService().currentUser;
    final label = (user == null || user.isAnonymous)
        ? 'Tamu (anonim)'
        : (user.displayName ?? user.email ?? '');

    return Scaffold(
      appBar: AppBar(title: const Text('Beranda')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Masuk sebagai: $label'),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () async {
                await AuthService().signOut();
                if (!context.mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const SplashScreen()),
                  (route) => false,
                );
              },
              child: const Text('Keluar'),
            ),
          ],
        ),
      ),
    );
  }
}
