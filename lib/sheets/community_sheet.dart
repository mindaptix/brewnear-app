import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/meet_fields.dart';

/// Starts a community. Returns it, or null when nothing was created.
Future<Community?> showCommunitySheet(BuildContext context) =>
    showModalBottomSheet<Community>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CommunitySheet(),
    );

class CommunitySheet extends ConsumerStatefulWidget {
  const CommunitySheet({super.key});

  @override
  ConsumerState<CommunitySheet> createState() => _CommunitySheetState();
}

class _CommunitySheetState extends ConsumerState<CommunitySheet> {
  final _name = TextEditingController();
  final _about = TextEditingController();
  final _when = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _about.dispose();
    _when.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final notifier = ref.read(appProvider.notifier);
    if (_name.text.trim().length < 3 || _about.text.trim().isEmpty) {
      notifier.showToast('Add a name and what it is about');
      return;
    }
    setState(() => _busy = true);
    final community = await notifier.createCommunity(
      name: _name.text,
      about: _about.text,
      when: _when.text,
    );
    if (!mounted) return;
    if (community != null) {
      Navigator.of(context).pop(community);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appProvider);
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        28 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Start a community',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              state.hasLocation
                  ? 'People within 5 km of ${state.activeLocationName} can find and join it.'
                  : 'Set your location first, so people nearby can find it.',
              style: const TextStyle(fontSize: 13.5, color: AppColors.muted),
            ),
            const FieldTitle('Name'),
            TextField(
              controller: _name,
              maxLength: 60,
              decoration: softInput('e.g. Lunch walkers'),
            ),
            const FieldTitle('What is it about?'),
            TextField(
              controller: _about,
              maxLength: 300,
              minLines: 2,
              maxLines: 4,
              decoration: softInput('Who should join, and what you do'),
            ),
            const FieldTitle('When and where you meet (optional)'),
            TextField(
              controller: _when,
              maxLength: 60,
              decoration: softInput('e.g. Fridays, 5 PM · Lobby café'),
            ),
            const SizedBox(height: 18),
            BrewButton(
              label: _busy ? 'Creating…' : 'Create community',
              fullWidth: true,
              onTap: _busy || !state.hasLocation ? null : _create,
            ),
          ],
        ),
      ),
    );
  }
}
