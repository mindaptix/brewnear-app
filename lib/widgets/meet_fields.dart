import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/time_slots.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class FieldTitle extends StatelessWidget {
  final String text;
  const FieldTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.ink2,
      ),
    ),
  );
}

InputDecoration softInput(String hint) => InputDecoration(
  hintText: hint,
  hintStyle: const TextStyle(color: AppColors.muted),
  filled: true,
  fillColor: AppColors.surface,
  counterText: '',
  contentPadding: const EdgeInsets.all(14),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: AppColors.line, width: 1.5),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: AppColors.brand, width: 1.5),
  ),
);

class ChoicePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const ChoicePill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? AppColors.esp : AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: selected ? AppColors.esp : AppColors.line),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : AppColors.ink2,
        ),
      ),
    ),
  );
}

/// A few good times, or any other one from a picker.
class TimeField extends StatefulWidget {
  final DateTime value;
  final ValueChanged<DateTime> onChanged;

  const TimeField({super.key, required this.value, required this.onChanged});

  @override
  State<TimeField> createState() => _TimeFieldState();
}

class _TimeFieldState extends State<TimeField> {
  final List<DateTime> _times = upcomingTimes();

  Future<void> _pick() async {
    final time = await pickSlot(context);
    if (time != null && mounted) widget.onChanged(time);
  }

  @override
  Widget build(BuildContext context) {
    final times = [..._times, if (!_times.contains(widget.value)) widget.value];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final time in times)
          ChoicePill(
            label: formatSlot(time),
            selected: time == widget.value,
            onTap: () => widget.onChanged(time),
          ),
        ChoicePill(label: 'Pick a time…', selected: false, onTap: _pick),
      ],
    );
  }
}

/// Where to meet: typed freely, or one of the real places nearby.
class PlaceField extends ConsumerStatefulWidget {
  final TextEditingController controller;
  const PlaceField({super.key, required this.controller});

  @override
  ConsumerState<PlaceField> createState() => _PlaceFieldState();
}

class _PlaceFieldState extends ConsumerState<PlaceField> {
  List<String> _nearby = const [];

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  Future<void> _load() async {
    final places = await ref.read(appProvider.notifier).fetchNearbyPlaces();
    if (!mounted) return;
    setState(() {
      _nearby = places
          .map((p) => p['name']?.toString().trim() ?? '')
          .where((name) => name.isNotEmpty && name.length <= 40)
          .toSet()
          .take(4)
          .toList();
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      TextField(
        controller: widget.controller,
        maxLength: 80,
        style: const TextStyle(fontSize: 15),
        onChanged: (_) => setState(() {}),
        decoration: softInput('Café or meeting spot (optional)'),
      ),
      if (_nearby.isNotEmpty) ...[
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final name in _nearby)
              ChoicePill(
                label: name,
                selected: widget.controller.text == name,
                onTap: () => setState(() => widget.controller.text = name),
              ),
          ],
        ),
      ],
    ],
  );
}
