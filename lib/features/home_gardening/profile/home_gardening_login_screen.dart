import 'package:flutter/material.dart';
import '/app/app_routes.dart';
import '/widgets/role_pill.dart';
import '/app/local_store.dart';

class HomeGardeningLoginScreen extends StatelessWidget {
  const HomeGardeningLoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Home Gardening Login')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Welcome to AgroAI Pro',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            RolePill(
              roleKey: 'gardening',
              label: 'Home Gardener',
              icon: Icons.yard_outlined,
              selected: true,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () async {
                // Persist gardening role so the shared auth flow can hide/show
                // role-specific features (e.g., voice assistant for farmers).
                await LocalStore.setUserRole('gardening');
                // Mark intros as seen for gardening so users skip farmer voice intro.
                await LocalStore.setVoiceIntroSeen(true);
                await LocalStore.setSpeechIntroSeen(true);
                if (!context.mounted) return;
                Navigator.of(context).pushReplacementNamed(AppRoutes.auth);
              },
              child: const Text('Sign in or create account'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () => Navigator.of(
                context,
              ).pushReplacementNamed(AppRoutes.gardeningHome),
              child: const Text('Sign in (demo)'),
            ),
          ],
        ),
      ),
    );
  }
}
