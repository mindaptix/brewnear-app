import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/api_client.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

Widget _field(
  TextEditingController controller,
  String hint, {
  bool obscure = false,
  TextInputType? keyboard,
}) => Padding(
  padding: const EdgeInsets.only(top: 12),
  child: TextField(
    controller: controller,
    obscureText: obscure,
    keyboardType: keyboard,
    autocorrect: false,
    decoration: InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    ),
  ),
);

Widget _error(String? text) => text == null
    ? const SizedBox.shrink()
    : Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text(
          text,
          style: const TextStyle(color: AppColors.red, fontSize: 13),
        ),
      );

/// Emails a code, then sets a new password with it.
class ResetPasswordDialog extends ConsumerStatefulWidget {
  final String email;
  const ResetPasswordDialog({super.key, this.email = ''});

  @override
  ConsumerState<ResetPasswordDialog> createState() =>
      _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends ConsumerState<ResetPasswordDialog> {
  late final _email = TextEditingController(text: widget.email);
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;
  String? _problem;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (!RegExp(r'^[^@ ]+@[^@ ]+\.[^@ ]+$').hasMatch(_email.text.trim())) {
      setState(() => _problem = 'Enter a valid email');
      return;
    }
    if (_codeSent && _password.text.length < 6) {
      setState(() => _problem = 'Use at least 6 characters');
      return;
    }
    setState(() {
      _busy = true;
      _problem = null;
    });
    final notifier = ref.read(appProvider.notifier);
    final navigator = Navigator.of(context);
    try {
      if (_codeSent) {
        await notifier.resetPassword(_email.text, _code.text, _password.text);
        if (mounted) navigator.pop();
        return;
      }
      await notifier.requestPasswordReset(_email.text);
      if (mounted) setState(() => _codeSent = true);
    } on ApiException catch (error) {
      if (mounted) setState(() => _problem = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: AppColors.canvas,
    title: const Text('Reset password'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _codeSent
                ? 'If ${_email.text.trim()} has an account, a 6-digit code is on its way. Check spam too.'
                : 'We will email you a code to set a new password.',
          ),
          if (!_codeSent)
            _field(_email, 'Email', keyboard: TextInputType.emailAddress)
          else ...[
            _field(_code, '6-digit code', keyboard: TextInputType.number),
            _field(_password, 'New password', obscure: true),
          ],
          _error(_problem),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      TextButton(
        onPressed: _busy ? null : _next,
        child: Text(
          _busy
              ? 'Please wait…'
              : _codeSent
              ? 'Change password'
              : 'Send code',
        ),
      ),
    ],
  );
}

class VerifyEmailDialog extends ConsumerStatefulWidget {
  const VerifyEmailDialog({super.key});

  @override
  ConsumerState<VerifyEmailDialog> createState() => _VerifyEmailDialogState();
}

class _VerifyEmailDialogState extends ConsumerState<VerifyEmailDialog> {
  final _code = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    setState(() => _busy = true);
    final done = await ref.read(appProvider.notifier).verifyEmail(_code.text);
    if (!mounted) return;
    if (done) {
      Navigator.of(context).pop();
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: AppColors.canvas,
    title: const Text('Verify your email'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Enter the 6-digit code sent to ${ref.watch(appProvider).me.email}.',
        ),
        _field(_code, '6-digit code', keyboard: TextInputType.number),
      ],
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      TextButton(
        onPressed: _busy ? null : _verify,
        child: Text(_busy ? 'Checking…' : 'Verify'),
      ),
    ],
  );
}

class DeleteAccountDialog extends ConsumerStatefulWidget {
  const DeleteAccountDialog({super.key});

  @override
  ConsumerState<DeleteAccountDialog> createState() =>
      _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends ConsumerState<DeleteAccountDialog> {
  final _password = TextEditingController();
  bool _busy = false;
  String? _problem;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (_password.text.isEmpty) {
      setState(() => _problem = 'Enter your password');
      return;
    }
    setState(() {
      _busy = true;
      _problem = null;
    });
    // On success the app closes this dialog and returns to the first screen.
    final problem = await ref
        .read(appProvider.notifier)
        .deleteAccount(_password.text);
    if (!mounted || problem == null) return;
    setState(() {
      _busy = false;
      _problem = problem;
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: AppColors.canvas,
    title: const Text('Delete account?'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Your profile, photos, posts, requests, plans and messages are removed for good. This cannot be undone.',
        ),
        _field(_password, 'Your password', obscure: true),
        _error(_problem),
      ],
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      TextButton(
        onPressed: _busy ? null : _delete,
        child: Text(
          _busy ? 'Deleting…' : 'Delete for good',
          style: const TextStyle(color: AppColors.red),
        ),
      ),
    ],
  );
}
