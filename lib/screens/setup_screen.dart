import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../models/models.dart';
import '../services/social_links.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/illustrations.dart';
import '../widgets/terms_consent.dart';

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
  late final Map<String, TextEditingController> _socialCtrls;
  late final TextEditingController _tagsCtrl;
  late final List<(TextEditingController, TextEditingController)> _jobs;
  bool _agreed = false;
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
    _tagsCtrl = TextEditingController(text: me.tags.join(', '));
    _jobs = [
      for (final job in me.past)
        (
          TextEditingController(text: job.title),
          TextEditingController(text: job.company),
        ),
    ];
    _socialCtrls = {
      'linkedin': TextEditingController(text: me.linkedin),
      'instagram': TextEditingController(text: me.instagram),
      'youtube': TextEditingController(text: me.youtube),
      'facebook': TextEditingController(text: me.facebook),
    };
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _roleCtrl.dispose();
    _coCtrl.dispose();
    _bioCtrl.dispose();
    _tagsCtrl.dispose();
    for (final (title, company) in _jobs) {
      title.dispose();
      company.dispose();
    }
    for (final ctrl in _socialCtrls.values) {
      ctrl.dispose();
    }
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 420,
        imageQuality: 82,
      );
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

  static List<String> _splitTags(String text) => text
      .split(',')
      .map((t) => t.trim())
      .where((t) => t.isNotEmpty)
      .toSet()
      .toList();

  String? _checkTags(String? value) {
    final tags = _splitTags(value ?? '');
    if (tags.length > 8) return 'Add up to 8 skills';
    if (tags.any((t) => t.length > 30)) {
      return 'Keep each skill under 30 letters';
    }
    return null;
  }

  Future<void> _handleSubmit() async {
    setState(() => _submitted = true);
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid || (!ref.read(appProvider).onboarded && !_agreed)) {
      ref
          .read(appProvider.notifier)
          .showToast('Please check the marked fields');
      return;
    }

    final notifier = ref.read(appProvider.notifier);
    setState(() => _saving = true);
    try {
      if (ref.read(appProvider).onboarded) {
        await notifier.saveProfile({
          'name': _nameCtrl.text.trim(),
          'role': _roleCtrl.text.trim(),
          'co': _coCtrl.text.trim(),
          'bio': _bioCtrl.text.trim(),
          'tags': _splitTags(_tagsCtrl.text),
          'past': [
            for (final (title, company) in _jobs)
              if (title.text.trim().isNotEmpty)
                PastRole(title.text.trim(), company.text.trim()).toJson(),
          ],
          for (final entry in _socialCtrls.entries)
            entry.key: entry.value.text.trim(),
        });
      } else {
        await notifier.register(
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
          name: _nameCtrl.text,
          role: _roleCtrl.text,
          co: _coCtrl.text,
          bio: _bioCtrl.text,
          acceptedTerms: _agreed,
        );
      }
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
                  AppIconButton(
                    icon: Icons.chevron_left_rounded,
                    onTap: notifier.backFromSetup,
                  ),
                  Text(
                    s.onboarded ? 'Edit profile' : 'Create profile',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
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
                  autovalidateMode: _submitted
                      ? AutovalidateMode.onUserInteraction
                      : AutovalidateMode.disabled,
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
                        'Fields marked * are required so people nearby know who they are meeting.',
                        style: TextStyle(
                          fontSize: 14.5,
                          color: AppColors.muted,
                        ),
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
                                    border: Border.all(
                                      color: AppColors.canvas,
                                      width: 3,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.image_outlined,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      _fieldLabel('Full name'),
                      _textField(
                        _nameCtrl,
                        'Enter your full name',
                        'Full name',
                      ),
                      _fieldLabel('Designation'),
                      _textField(
                        _roleCtrl,
                        'e.g. Product Manager, Founder',
                        'Designation',
                      ),
                      _fieldLabel('Company'),
                      _textField(_coCtrl, 'Enter your company name', 'Company'),
                      _fieldLabel('About'),
                      TextFormField(
                        controller: _bioCtrl,
                        maxLines: 3,
                        maxLength: 240,
                        validator: (v) => _required(v, 'About'),
                        style: const TextStyle(fontSize: 15.5, height: 1.4),
                        decoration: _inputDecoration(
                          'Tell people nearby what you work on or like to chat about…',
                        ),
                      ),
                      if (s.onboarded) ...[
                        ..._workFields(),
                        const SizedBox(height: 22),
                        const Text(
                          'Social links',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Text(
                          'Optional. Add a username or a profile link.',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.muted,
                          ),
                        ),
                        for (final (key, network, label) in const [
                          ('linkedin', 'li', 'LinkedIn'),
                          ('instagram', 'ig', 'Instagram'),
                          ('youtube', 'yt', 'YouTube'),
                          ('facebook', 'fb', 'Facebook'),
                        ]) ...[
                          _fieldLabel(label, required: false),
                          TextFormField(
                            controller: _socialCtrls[key],
                            autocorrect: false,
                            maxLength: 200,
                            validator: (value) =>
                                (value ?? '').trim().isEmpty ||
                                    socialUri(network, value) != null
                                ? null
                                : 'Enter your $label username or link',
                            decoration: _inputDecoration(
                              '$label username or link',
                            ).copyWith(counterText: ''),
                          ),
                        ],
                      ],
                      if (!s.onboarded) ...[
                        _fieldLabel('Email'),
                        TextFormField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          validator: (value) =>
                              value != null &&
                                  RegExp(r'^[^@ ]+@[^@ ]+\.[^@ ]+$')
                                      .hasMatch(value.trim())
                              ? null
                              : 'Enter a valid email',
                          decoration: _inputDecoration('you@example.com'),
                        ),
                        _fieldLabel('Password'),
                        TextFormField(
                          controller: _passwordCtrl,
                          obscureText: true,
                          validator: (value) =>
                              value != null && value.length >= 6
                              ? null
                              : 'Use at least 6 characters',
                          decoration: _inputDecoration('At least 6 characters'),
                        ),
                        const SizedBox(height: 12),
                        TermsConsent(
                          value: _agreed,
                          onChanged: (v) => setState(() => _agreed = v),
                          error: _submitted && !_agreed
                              ? 'Please confirm this to join'
                              : null,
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
                label: _saving
                    ? 'Please wait…'
                    : (s.onboarded ? 'Save profile' : 'Start exploring'),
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

  List<Widget> _workFields() => [
    _fieldLabel('Skills', required: false),
    TextFormField(
      controller: _tagsCtrl,
      validator: _checkTags,
      decoration: _inputDecoration('e.g. Hiring, Figma, Fundraising'),
    ),
    const SizedBox(height: 4),
    const Text(
      'Separate them with commas, up to 8.',
      style: TextStyle(fontSize: 12.5, color: AppColors.muted),
    ),
    const SizedBox(height: 22),
    const Text(
      'Past jobs',
      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
    ),
    for (final job in _jobs)
      Padding(
        key: ObjectKey(job),
        padding: const EdgeInsets.only(top: 10),
        child: Row(
          children: [
            Expanded(
              child: TextFormField(
                controller: job.$1,
                maxLength: 60,
                validator: (v) =>
                    (v ?? '').trim().isEmpty && job.$2.text.trim().isNotEmpty
                    ? 'Add the job title'
                    : null,
                decoration: _inputDecoration('Job title')
                    .copyWith(counterText: ''),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextFormField(
                controller: job.$2,
                maxLength: 60,
                decoration: _inputDecoration('Company')
                    .copyWith(counterText: ''),
              ),
            ),
            IconButton(
              tooltip: 'Remove job',
              icon: const Icon(Icons.close_rounded),
              onPressed: () {
                setState(() => _jobs.remove(job));
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  job.$1.dispose();
                  job.$2.dispose();
                });
              },
            ),
          ],
        ),
      ),
    if (_jobs.length < 5)
      TextButton.icon(
        onPressed: () => setState(
          () => _jobs.add((TextEditingController(), TextEditingController())),
        ),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add a past job'),
      ),
  ];

  Widget _fieldLabel(String label, {bool required = true}) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 6),
      child: RichText(
        text: TextSpan(
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.ink2,
          ),
          children: [
            TextSpan(text: label),
            if (required)
              const TextSpan(
                text: ' *',
                style: TextStyle(color: Color(0xFFDD3333)),
              ),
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
