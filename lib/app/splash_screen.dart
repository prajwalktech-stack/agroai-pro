import 'dart:async';
import 'package:flutter/material.dart';
import 'app_routes.dart';
import 'local_store.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _scale = CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeIn);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.16),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _controller.forward();

    // Hold splash for ~2s then check auth and navigate
    _timer = Timer(const Duration(milliseconds: 2000), () {
      if (!mounted) return;
      _checkAuthAndNavigate();
    });
  }

  Future<void> _checkAuthAndNavigate() async {
    try {
      // No authentication required — check if a role has already been chosen
      final role = await LocalStore.getUserRole();

      if (!mounted) return;

      if (role == null) {
        // First launch: no role set, start language/role selection flow
        Navigator.of(context).pushReplacementNamed(AppRoutes.language);
        return;
      }

      // Role already saved — navigate directly to the appropriate home screen
      switch (role) {
        case 'farmer':
          Navigator.of(context).pushReplacementNamed(AppRoutes.home);
          break;
        case 'student':
          Navigator.of(context).pushReplacementNamed(AppRoutes.studentHome);
          break;
        case 'gardening':
          Navigator.of(context).pushReplacementNamed(AppRoutes.gardeningHome);
          break;
        default:
          Navigator.of(context).pushReplacementNamed(AppRoutes.language);
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(AppRoutes.language);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: cs.surface,
      body: Stack(
        children: [
          // subtle animated background tint based on the controller value
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final t = Curves.easeInOut.transform(_controller.value) * 0.18;
              final bg =
                  Color.lerp(cs.surface, cs.surfaceContainerHighest, t) ??
                  cs.surface;
              return Container(color: bg);
            },
          ),
          Center(
            child: FadeTransition(
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: ScaleTransition(
                  scale: _scale,
                  child: _LogoBadge(colorScheme: cs),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LogoBadge extends StatelessWidget {
  final ColorScheme colorScheme;
  const _LogoBadge({required this.colorScheme});

  @override
  Widget build(BuildContext context) {
    final cs = colorScheme;
    final w = MediaQuery.of(context).size.width;
    final computed = (w * 0.5).clamp(160.0, 260.0).toDouble();
    return Container(
      width: computed,
      height: computed,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [cs.primary, cs.primaryContainer],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: cs.primary.withValues(alpha: 0.25),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipOval(
        child: Image.asset(
          'assets/images/logo.jpg',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stack) =>
              Icon(Icons.eco, color: cs.onPrimary, size: 96),
        ),
      ),
    );
  }
}
