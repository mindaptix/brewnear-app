import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../services/time_slots.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/illustrations.dart';
import '../widgets/meet_fields.dart';

class AskSheet extends ConsumerStatefulWidget {
  final Person person;

  const AskSheet({super.key, required this.person});

  @override
  ConsumerState<AskSheet> createState() => _AskSheetState();
}

class _AskSheetState extends ConsumerState<AskSheet> {
  late String _kind;
  DateTime _time = upcomingTimes().first;
  final _placeCtrl = TextEditingController();
  bool _sending = false;
  late final TextEditingController _noteCtrl;

  @override
  void initState() {
    super.initState();
    final state = ref.read(appProvider);
    _kind = state.selectedKind;
    _noteCtrl = TextEditingController();
  }

  /// Stays open until the request has really gone out.
  Future<void> _send() async {
    setState(() => _sending = true);
    final sent = await ref
        .read(appProvider.notifier)
        .sendCoffeeRequest(
          widget.person.id,
          _kind,
          _time,
          place: _placeCtrl.text,
          note: _noteCtrl.text,
        );
    if (!mounted) return;
    if (sent) {
      Navigator.of(context).pop();
    } else {
      setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _placeCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appProvider);
    final p = widget.person;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      padding: EdgeInsets.fromLTRB(20, 10, 20, 28 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFDDD0C3),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            Row(
              children: [
                PersonAvatar(personId: p.id, size: 52, me: state.me),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ask ${p.firstName} out for…',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${p.role} · ${formatAway(p.dist)}',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'What',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.ink2,
              ),
            ),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.55,
              children: kMeetKinds.map((k) {
                final on = _kind == k.id;
                return GestureDetector(
                  onTap: () => setState(() => _kind = k.id),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: k.bg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: on ? AppColors.ink : Colors.transparent,
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(k.icon, color: k.color, size: 19),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              k.label,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              k.sub,
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.ink2,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const FieldTitle('When'),
            TimeField(
              value: _time,
              onChanged: (time) => setState(() => _time = time),
            ),
            const FieldTitle('Where'),
            PlaceField(controller: _placeCtrl),
            const FieldTitle('Note'),
            TextField(
              controller: _noteCtrl,
              maxLength: 140,
              maxLines: 3,
              minLines: 2,
              style: const TextStyle(fontSize: 15),
              decoration: softInput('Write a short note for ${p.firstName}…'),
            ),
            const SizedBox(height: 16),
            BrewButton(
              label: _sending
                  ? 'Sending…'
                  : 'Send ${kindById(_kind).label.toLowerCase()} request',
              icon: Icons.send_rounded,
              fullWidth: true,
              onTap: _sending ? null : _send,
            ),
          ],
        ),
      ),
    );
  }
}
