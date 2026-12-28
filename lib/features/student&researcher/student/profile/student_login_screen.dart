// Three-tier translation: Google Translation API → Azure Translation API → Offline Static Translations
import 'package:flutter/material.dart';
import '/widgets/role_pill.dart';
import '/services/translation/translation_mixin.dart';

class StudentLoginScreen extends StatefulWidget {
  const StudentLoginScreen({super.key});

  @override
  State<StudentLoginScreen> createState() => _StudentLoginScreenState();
}

class _StudentLoginScreenState extends State<StudentLoginScreen>
    with TranslationMixin {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _preloadStudentLoginTranslations();
  }

  void _preloadStudentLoginTranslations() {
    // Screen title and header
    tr('Student Login');
    tr('Welcome to AgroAI Pro');

    // Role selection
    tr('Student');
    tr('Researcher');
    tr('Select Role');
    tr('Choose your role');

    // Form fields
    tr('Email');
    tr('Password');
    tr('Email Address');
    tr('Enter your email');
    tr('Enter your password');

    // Actions
    tr('Sign in');
    tr('Sign In');
    tr('Login');
    tr('Log In');
    tr('Submit');

    // Links and options
    tr('Forgot Password?');
    tr('Forgot password');
    tr('Don\'t have an account?');
    tr('Sign up');
    tr('Create account');
    tr('Register');
    tr('New user');

    // Validation messages
    tr('Please enter your email');
    tr('Please enter your password');
    tr('Invalid email format');
    tr('Password too short');
    tr('Email is required');
    tr('Password is required');

    // Status messages
    tr('Loading...');
    tr('Signing in...');
    tr('Please wait');
    tr('Processing');

    // Success messages
    tr('Login successful');
    tr('Welcome back');
    tr('Logged in successfully');

    // Error messages
    tr('Login failed');
    tr('Invalid credentials');
    tr('Email or password incorrect');
    tr('Account not found');
    tr('Network error');
    tr('Connection failed');
    tr('Please try again');
    tr('Error occurred');

    // Additional options
    tr('Remember me');
    tr('Stay logged in');
    tr('Use biometric');
    tr('Fingerprint');
    tr('Face ID');

    // Help and support
    tr('Need help?');
    tr('Contact support');
    tr('Help');
    tr('Support');

    // Common UI elements
    tr('Cancel');
    tr('OK');
    tr('Close');
    tr('Back');
    tr('Next');
    tr('Continue');

    debugPrint('✅ Student Login Screen: All translations preloaded');
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    await Future.delayed(const Duration(seconds: 1));
    setState(() => _busy = false);
    // For now, navigate to student home. Replace with real auth.
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed('/student-home');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('Student Login'))),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const SizedBox(height: 8),
            Text(
              tr('Welcome to AgroAI Pro'),
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.center,
              child: RoleSelector(
                roles: [
                  {
                    'roleKey': 'student',
                    'label': tr('Student'),
                    'icon': Icons.school_outlined,
                  },
                ],
                onChanged: (_) {},
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _email,
              decoration: InputDecoration(labelText: tr('Email')),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _password,
              decoration: InputDecoration(labelText: tr('Password')),
              obscureText: true,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const CircularProgressIndicator()
                  : Text(tr('Sign in')),
            ),
          ],
        ),
      ),
    );
  }
}
