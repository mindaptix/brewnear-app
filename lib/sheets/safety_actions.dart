import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

const _danger = Color(0xFFDD3333);

/// Asks first, then blocks. Returns true when the person was blocked.
Future<bool> confirmBlock(
  BuildContext context,
  WidgetRef ref,
  Person person,
) async {
  final notifier = ref.read(appProvider.notifier);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.canvas,
      title: Text('Block ${person.firstName}?'),
      content: const Text(
        'You will not see each other on the radar, in posts or in chat. '
        'They will not be told. You can undo this in Privacy.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Block', style: TextStyle(color: _danger)),
        ),
      ],
    ),
  );
  if (confirmed != true) return false;
  return notifier.blockPerson(person.id);
}

/// Reports a person, one of their posts, or a problem with the app.
Future<void> showReportDialog(
  BuildContext context,
  WidgetRef ref, {
  Person? person,
  String? targetId,
  String? postId,
}) => showDialog<void>(
  context: context,
  builder: (_) => _ReportDialog(
    notifier: ref.read(appProvider.notifier),
    title: postId != null
        ? 'Report this post'
        : person != null
        ? 'Report ${person.firstName}'
        : 'Report a problem',
    targetId: person?.id ?? targetId,
    postId: postId,
  ),
);

class _ReportDialog extends StatefulWidget {
  final AppNotifier notifier;
  final String title;
  final String? targetId;
  final String? postId;

  const _ReportDialog({
    required this.notifier,
    required this.title,
    this.targetId,
    this.postId,
  });

  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  static const _reasons = [
    'Harassment or threats',
    'Fake profile',
    'Spam or selling',
    'Inappropriate photo or text',
    'Something else',
  ];

  final _details = TextEditingController();
  String _reason = _reasons.last;
  bool _busy = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final aboutSomeone = widget.targetId != null;
    if (_details.text.trim().isEmpty &&
        (!aboutSomeone || _reason == _reasons.last)) {
      widget.notifier.showToast('Tell us what happened');
      return;
    }
    setState(() => _busy = true);
    final post = widget.postId;
    final sent = await widget.notifier.submitReport(
      reason: aboutSomeone ? _reason : 'Problem report',
      details: [
        if (post != null) 'Post $post',
        _details.text.trim(),
      ].join('\n').trim(),
      targetId: widget.targetId,
    );
    if (!mounted) return;
    if (sent) {
      Navigator.of(context).pop();
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.canvas,
      title: Text(
        widget.title,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.targetId != null)
              RadioGroup<String>(
                groupValue: _reason,
                onChanged: (value) => setState(() => _reason = value!),
                child: Column(
                  children: [
                    for (final reason in _reasons)
                      RadioListTile<String>(
                        contentPadding: EdgeInsets.zero,
                        dense: true,
                        value: reason,
                        title: Text(reason),
                      ),
                  ],
                ),
              ),
            TextField(
              controller: _details,
              maxLines: 3,
              maxLength: 900,
              decoration: InputDecoration(
                hintText: 'Tell us what went wrong…',
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel', style: TextStyle(color: AppColors.muted)),
        ),
        TextButton(
          onPressed: _busy ? null : _send,
          child: Text(_busy ? 'Sending…' : 'Send'),
        ),
      ],
    );
  }
}
