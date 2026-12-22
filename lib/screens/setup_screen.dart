import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../models/models.dart';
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
  late final TextEditingController _nameCtrl;
  late final TextEditingController _roleCtrl;
  late final TextEditingController _coCtrl;
  late final TextEditingController _bioCtrl;
  late final TextEditingController _liCtrl;
  late final TextEditingController _igCtrl;
  late final TextEditingController _ytCtrl;
  late final TextEditingController _fbCtrl;
  final ImagePicker _picker = ImagePicker();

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
    _liCtrl = TextEditingController(text: isEditing ? me.linkedin : '');
    _igCtrl = TextEditingController(text: isEditing ? me.instagram : '');
    _ytCtrl = TextEditingController(text: isEditing ? me.youtube : '');
    _fbCtrl = TextEditingController(text: isEditing ? me.facebook : '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _roleCtrl.dispose();
    _coCtrl.dispose();
    _bioCtrl.dispose();
    _liCtrl.dispose();
    _igCtrl.dispose();
    _ytCtrl.dispose();
    _fbCtrl.dispose();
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

  void _handleBack() {
    final s = ref.read(appProvider);
    final notifier = ref.read(appProvider.notifier);
    if (s.setupStep > 0) {
      notifier.setSetupStep(s.setupStep - 1);
    } else {
      notifier.backFromSetup();
    }
  }

  void _handleNext() {
    final s = ref.read(appProvider);
    final notifier = ref.read(appProvider.notifier);
    if (s.setupStep == 0) {
      notifier.updateProfileBasics(
        name: _nameCtrl.text,
        role: _roleCtrl.text,
        co: _coCtrl.text,
        bio: _bioCtrl.text,
      );
      notifier.setSetupStep(1);
    } else if (s.setupStep == 1) {
      notifier.setSetupStep(2);
    } else {
      notifier.updateSocials(
        li: _liCtrl.text,
        ig: _igCtrl.text,
        yt: _ytCtrl.text,
        fb: _fbCtrl.text,
      );
      notifier.completeSetup();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appProvider);
    final st = s.setupStep;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AppIconButton(icon: Icons.chevron_left_rounded, onTap: _handleBack),
                  Text(
                    'Step ${st + 1} of 3',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.muted),
                  ),
                  const SizedBox(width: 42),
                ],
              ),
            ),

            // Progress bars
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: List.generate(3, (i) {
                  return Expanded(
                    child: Container(
                      height: 5,
                      margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
                      decoration: BoxDecoration(
                        color: i <= st ? AppColors.brand : const Color(0xFFEADFD3),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  );
                }),
              ),
            ),

            // Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                child: switch (st) {
                  0 => _buildStep1(s.me),
                  1 => _buildStep2(s.me.buildingIndex),
                  _ => _buildStep3(s.socShowOnlyAfterCoffee),
                },
              ),
            ),

            // Continue button
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
              child: BrewButton(
                label: st == 2 ? (s.onboarded ? 'Save profile' : 'Start exploring') : 'Continue',
                icon: Icons.arrow_forward_rounded,
                iconAfter: true,
                fullWidth: true,
                onTap: _handleNext,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep1(UserProfile me) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Who are you\nat work?',
          style: TextStyle(fontSize: 28, height: 1.08, letterSpacing: -0.8, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        const Text(
          'This is what people nearby see first.',
          style: TextStyle(fontSize: 14.5, color: AppColors.muted),
        ),
        const SizedBox(height: 20),
        Center(
          child: GestureDetector(
            onTap: _pickPhoto,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                PersonAvatar(personId: 'me', size: 88, me: me),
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
        _textField(_nameCtrl, 'Full name'),
        _fieldLabel('Designation'),
        _textField(_roleCtrl, 'Designation'),
        _fieldLabel('Company'),
        _textField(_coCtrl, 'Company'),
        _fieldLabel('About'),
        TextField(
          controller: _bioCtrl,
          maxLines: 3,
          maxLength: 240,
          style: const TextStyle(fontSize: 15.5, height: 1.4),
          decoration: InputDecoration(
            hintText: 'Tell people nearby what you work on or like to chat about…',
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
          ),
        ),
      ],
    );
  }

  Widget _buildStep2(int selected) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Where is\nyour office?',
          style: TextStyle(fontSize: 28, height: 1.08, letterSpacing: -0.8, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        const Text(
          'We only share your building, never your exact spot.',
          style: TextStyle(fontSize: 14.5, color: AppColors.muted),
        ),
        const SizedBox(height: 18),
        BrewButton(
          label: 'Use current GPS location',
          icon: Icons.my_location_rounded,
          variant: BrewButtonVariant.ghost,
          fullWidth: true,
          onTap: () => ref.read(appProvider.notifier).fetchAndUseCurrentLocation(),
        ),
        const SizedBox(height: 14),
        ...kBuildings.map((b) {
          final isOn = b.index == selected;
          return GestureDetector(
            onTap: () => ref.read(appProvider.notifier).setBuilding(b.index),
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isOn ? AppColors.brandTint : AppColors.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: isOn ? AppColors.brand : AppColors.line, width: 1.5),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: isOn ? AppColors.brandSoft : AppColors.canvas,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.apartment_rounded, color: AppColors.brandDeep),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(b.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                        Text(
                          b.index == 0 ? 'You are here' : '${formatDist(b.dist)} away',
                          style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isOn ? AppColors.brand : Colors.transparent,
                      border: Border.all(color: isOn ? AppColors.brand : AppColors.line, width: 2),
                    ),
                    child: isOn ? const Icon(Icons.check_rounded, size: 14, color: Colors.white) : null,
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildStep3(bool socShowOnlyAfterCoffee) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Link your\nsocials',
          style: TextStyle(fontSize: 28, height: 1.08, letterSpacing: -0.8, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        const Text(
          'Show your work beyond the job title.',
          style: TextStyle(fontSize: 14.5, color: AppColors.muted),
        ),
        const SizedBox(height: 18),
        _socialInput('in', const Color(0xFF0A66C2), 'LinkedIn username', _liCtrl),
        _socialInput('IG', const Color(0xFFD62976), 'Instagram username', _igCtrl),
        _socialInput('▶', const Color(0xFFE00000), 'YouTube username', _ytCtrl),
        _socialInput('f', const Color(0xFF1877F2), 'Facebook username', _fbCtrl),
        const SizedBox(height: 6),
        AppCard(
          padding: const EdgeInsets.all(14),
          borderRadius: 18,
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Show only after coffee', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                    SizedBox(height: 2),
                    Text(
                      'Socials unlock once you accept a request',
                      style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              Switch.adaptive(
                value: socShowOnlyAfterCoffee,
                activeTrackColor: AppColors.ok,
                onChanged: (_) => ref.read(appProvider.notifier).toggleSocShowOnlyAfterCoffee(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 6),
      child: Text(
        label,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.ink2),
      ),
    );
  }

  Widget _textField(TextEditingController ctrl, String hint) {
    return TextField(
      controller: ctrl,
      style: const TextStyle(fontSize: 16),
      decoration: InputDecoration(
        hintText: hint,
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
      ),
    );
  }

  Widget _socialInput(String badge, Color color, String hint, TextEditingController ctrl) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line, width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
            alignment: Alignment.center,
            child: Text(
              badge,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: ctrl,
              style: const TextStyle(fontSize: 16),
              decoration: InputDecoration(
                hintText: hint,
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
