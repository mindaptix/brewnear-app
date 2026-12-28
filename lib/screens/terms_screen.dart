import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/terms_consent.dart';

/// Shown once to people who signed up before the terms existed.
class TermsScreen extends ConsumerStatefulWidget {
  const TermsScreen({super.key});

  @override
  ConsumerState<TermsScreen> createState() => _TermsScreenState();
}

class _TermsScreenState extends ConsumerState<TermsScreen> {
  bool _agreed = false;
  bool _busy = false;

  Future<void> _accept() async {
    setState(() => _busy = true);
    await ref.read(appProvider.notifier).acceptTerms();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.canvas,
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 48, 20, 24),
        children: [
          const Text(
            'Before you continue',
            style: TextStyle(
              fontSize: 28,
              letterSpacing: -0.8,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'BrewNear now has community rules. Be respectful, use your real '
            'identity, and meet in public places. Harassment, sexual content, '
            'fake profiles and spam are not allowed, and accounts that break '
            'the rules can be suspended.',
            style: TextStyle(fontSize: 15, height: 1.5, color: AppColors.ink2),
          ),
          const SizedBox(height: 18),
          TermsConsent(
            value: _agreed,
            onChanged: (v) => setState(() => _agreed = v),
          ),
          const SizedBox(height: 18),
          BrewButton(
            label: _busy ? 'Please wait…' : 'Agree and continue',
            fullWidth: true,
            onTap: _agreed && !_busy ? _accept : null,
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: ref.read(appProvider.notifier).signOut,
            child: const Text('Sign out'),
          ),
        ],
      ),
    ),
  );
}
