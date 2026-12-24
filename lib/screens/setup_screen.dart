import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/illustrations.dart';

class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key});

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _roleCtrl;
  late final TextEditingController _coCtrl;
  late final TextEditingController _bioCtrl;
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  bool _submitted = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final state = ref.read(appProvider);
    final me = state.me;
    final isEditing = state.onboarded;
    _nameCtrl = TextEditingController(text: isEditing ? me.name : '');
    _roleCtrl = TextEditingController(text: isEditing ? me.role : '');
    _coCtrl = TextEditingController(text: isEditing ? me.co : '');
    _bioCtrl = TextEditingController(text: isEditing ? me.bio : '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _roleCtrl.dispose();
    _coCtrl.dispose();
    _bioCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 420, imageQuality: 82);
      if (file != null) {
        ref.read(appProvider.notifier).updateProfilePhoto(file.path);
      }
    } catch (_) {}
  }

  String? _required(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    return null;
  }

  Future<void> _handleSubmit() async {
    setState(() => _submitted = true);
    if (!(_formKey.currentState?.validate() ?? false)) {
      ref.read(appProvider.notifier).showToast('Please fill all required fields');
      return;
    }

    final notifier = ref.read(appProvider.notifier);
    notifier.updateProfileBasics(
      name: _nameCtrl.text,
      role: _roleCtrl.text,
      co: _coCtrl.text,
      bio: _bioCtrl.text,
    );
    if (ref.read(appProvider).onboarded) {
      notifier.completeSetup();
      return;
    }
    setState(() => _saving = true);
    try {
      await notifier.register(_emailCtrl.text, _passwordCtrl.text);
    } catch (error) {
      if (mounted) notifier.showToast(error.toString());
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appProvider);
    final notifier = ref.read(appProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AppIconButton(icon: Icons.chevron_left_rounded, onTap: notifier.backFromSetup),
                  Text(
                    s.onboarded ? 'Edit profile' : 'Create profile',
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.ink),
                  ),
                  const SizedBox(width: 42),
                ],
              ),
            ),

            // Form body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: Form(
                  key: _formKey,
                  autovalidateMode:
                      _submitted ? AutovalidateMode.onUserInteraction : AutovalidateMode.disabled,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Who are you\nat work?',
                        style: TextStyle(
                          fontSize: 28,
                          height: 1.08,
                          letterSpacing: -0.8,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'All fields are required so people nearby know who they are meeting.',
                        style: TextStyle(fontSize: 14.5, color: AppColors.muted),
                      ),
                      const SizedBox(height: 20),
                      Center(
                        child: GestureDetector(
                          onTap: _pickPhoto,
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              PersonAvatar(personId: 'me', size: 88, me: s.me),
                              Positioned(
                                right: -2,
                                bottom: -2,
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: AppColors.brand,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: AppColors.canvas, width: 3),
                                  ),
                                  child: const Icon(Icons.image_outlined, size: 16, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      _fieldLabel('Full name'),
                      _textField(_nameCtrl, 'Enter your full name', 'Full name'),
                      _fieldLabel('Designation'),
                      _textField(_roleCtrl, 'e.g. Product Manager, Founder', 'Designation'),
                      _fieldLabel('Company'),
                      _textField(_coCtrl, 'Enter your company name', 'Company'),
                      _fieldLabel('About'),
                      TextFormField(
                        controller: _bioCtrl,
                        maxLines: 3,
                        maxLength: 240,
                        validator: (v) => _required(v, 'About'),
                        style: const TextStyle(fontSize: 15.5, height: 1.4),
                        decoration: _inputDecoration('Tell people nearby what you work on or like to chat about…'),
                      ),
                      if (!s.onboarded) ...[
                        _fieldLabel('Email'),
                        TextFormField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) => value != null &&
                              RegExp(r'^[^@ ]+@[^@ ]+\.[^@ ]+$').hasMatch(value.trim())
                              ? null : 'Enter a valid email',
                          decoration: _inputDecoration('you@example.com'),
                        ),
                        _fieldLabel('Password'),
                        TextFormField(
                          controller: _passwordCtrl,
                          obscureText: true,
                          validator: (value) => value != null && value.length >= 6
                              ? null : 'Use at least 6 characters',
                          decoration: _inputDecoration('At least 6 characters'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // Submit button
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
              child: BrewButton(
                label: s.onboarded ? 'Save profile' : 'Start exploring',
                icon: Icons.arrow_forward_rounded,
                iconAfter: true,
                fullWidth: true,
                onTap: _saving ? null : _handleSubmit,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 6),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink2),
          children: [
            TextSpan(text: label),
            const TextSpan(text: ' *', style: TextStyle(color: Color(0xFFDD3333))),
          ],
        ),
      ),
    );
  }

  Widget _textField(TextEditingController ctrl, String hint, String label) {
    return TextFormField(
      controller: ctrl,
      validator: (v) => _required(v, label),
      style: const TextStyle(fontSize: 16),
      decoration: _inputDecoration(hint),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.muted),
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.line, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.brand, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFDD3333), width: 1.5),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFFDD3333), width: 1.5),
      ),
    );
  }
}
