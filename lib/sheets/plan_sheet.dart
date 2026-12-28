import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../services/time_slots.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/meet_fields.dart';
import 'ask_sheet.dart';

/// Asks for a new meetup with someone.
Future<void> showAskSheet(BuildContext context, Person person) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AskSheet(person: person),
    );

/// Changes when and where. Returns true when the plan was changed.
Future<bool> showPlanSheet(BuildContext context, Person person) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PlanSheet(person: person),
    ) ??
    false;

Future<bool> confirmCancelPlan(
  BuildContext context,
  WidgetRef ref,
  Person person,
) async {
  final notifier = ref.read(appProvider.notifier);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.canvas,
      title: const Text('Cancel this plan?'),
      content: Text(
        '${person.firstName} will be told. Your chat stays open, and you can '
        'ask again for another time.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Keep plan'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text(
            'Cancel plan',
            style: TextStyle(color: Color(0xFFDD3333)),
          ),
        ),
      ],
    ),
  );
  return confirmed == true && await notifier.cancelPlan(person.id);
}

class PlanSheet extends ConsumerStatefulWidget {
  final Person person;
  const PlanSheet({super.key, required this.person});

  @override
  ConsumerState<PlanSheet> createState() => _PlanSheetState();
}

class _PlanSheetState extends ConsumerState<PlanSheet> {
  late DateTime _time;
  late final TextEditingController _place;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final plan = ref.read(appProvider).plans[widget.person.id];
    final at = plan?.at;
    _time = at != null && at.isAfter(DateTime.now())
        ? at
        : upcomingTimes().first;
    _place = TextEditingController(text: plan?.place ?? '');
  }

  @override
  void dispose() {
    _place.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final changed = await ref
        .read(appProvider.notifier)
        .changePlan(widget.person.id, _time, _place.text);
    if (!mounted) return;
    if (changed) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Container(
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
          Text(
            'Change plan with ${widget.person.firstName}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const FieldTitle('When'),
          TimeField(
            value: _time,
            onChanged: (time) => setState(() => _time = time),
          ),
          const FieldTitle('Where'),
          PlaceField(controller: _place),
          const SizedBox(height: 18),
          BrewButton(
            label: _busy ? 'Saving…' : 'Save plan',
            fullWidth: true,
            onTap: _busy ? null : _save,
          ),
        ],
      ),
    ),
  );
}
