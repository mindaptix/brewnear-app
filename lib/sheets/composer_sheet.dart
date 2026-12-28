import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/illustrations.dart';

class ComposerSheet extends ConsumerStatefulWidget {
  /// Opened from a community: post there unless another place is picked.
  final String communityId;

  const ComposerSheet({super.key, this.communityId = ''});

  @override
  ConsumerState<ComposerSheet> createState() => _ComposerSheetState();
}

class _ComposerSheetState extends ConsumerState<ComposerSheet> {
  final TextEditingController _textCtrl = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final List<PostMedia> _media = [];
  late String _selectedComm = widget.communityId;

  @override
  void dispose() {
    _textCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1100,
        imageQuality: 82,
      );
      if (file != null && mounted) {
        setState(() {
          _media.add(PostMedia(type: PostMediaType.image, filePath: file.path));
        });
      }
    } catch (_) {}
  }

  Future<void> _pickVideo() async {
    try {
      final file = await _picker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(minutes: 2),
      );
      if (file != null && mounted) {
        setState(() {
          _media.add(PostMedia(type: PostMediaType.video, filePath: file.path));
        });
      }
    } catch (_) {}
  }

  void _submit() {
    final text = _textCtrl.text.trim();
    final notifier = ref.read(appProvider.notifier);
    if (text.isEmpty && _media.isEmpty) {
      notifier.showToast('Write something or add a photo/video');
      return;
    }
    if (_selectedComm.isEmpty && !ref.read(appProvider).hasLocation) {
      notifier.showToast(
        'Set your location first, so people nearby can see it',
      );
      return;
    }
    final firstImg = _media
        .where((m) => m.type == PostMediaType.image)
        .firstOrNull
        ?.filePath;
    notifier.addPost(
      text: text,
      imgPath: firstImg,
      media: List<PostMedia>.from(_media),
      commId: _selectedComm,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appProvider);
    final joinedComms = state.communities
        .where((c) => state.joined[c.id] == true)
        .toList();
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      padding: EdgeInsets.fromLTRB(20, 10, 20, 24 + bottomInset),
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
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.line),
                    ),
                    child: const Icon(Icons.close_rounded, size: 18),
                  ),
                ),
                const Expanded(
                  child: Text(
                    'New post',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ),
                BrewButton(label: 'Post', small: true, onTap: _submit),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                PersonAvatar(personId: 'me', size: 42, me: state.me),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.me.name,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      _selectedComm.isEmpty
                          ? 'Visible to people within 1 km'
                          : 'Visible to community members',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _textCtrl,
              autofocus: true,
              maxLength: 500,
              maxLines: 5,
              minLines: 4,
              style: const TextStyle(fontSize: 17, height: 1.45),
              decoration: const InputDecoration(
                hintText: 'Share a win, a talk, or your desk today',
                hintStyle: TextStyle(color: AppColors.muted),
                border: InputBorder.none,
                counterText: '',
              ),
            ),
            if (_media.isNotEmpty) ...[
              const SizedBox(height: 6),
              SizedBox(
                height: 160,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _media.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (_, i) {
                    final m = _media[i];
                    return Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            width: 160,
                            height: 160,
                            color: AppColors.esp,
                            child: m.type == PostMediaType.video
                                ? const Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.play_circle_fill_rounded,
                                          color: Colors.white,
                                          size: 42,
                                        ),
                                        SizedBox(height: 4),
                                        Text(
                                          'Video attached',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : (m.filePath != null
                                      ? Image.file(
                                          File(m.filePath!),
                                          width: 160,
                                          height: 160,
                                          fit: BoxFit.cover,
                                        )
                                      : const SizedBox.shrink()),
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: GestureDetector(
                            onTap: () => setState(() => _media.removeAt(i)),
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: AppColors.esp.withValues(alpha: 0.8),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.close_rounded,
                                color: Colors.white,
                                size: 15,
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
            if (joinedComms.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'Post in',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink2,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _commChip('Everyone nearby', ''),
                  ...joinedComms.map((c) => _commChip(c.name, c.id)),
                ],
              ),
            ],
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.only(top: 12),
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.line)),
              ),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppColors.brandSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.image_outlined,
                            size: 18,
                            color: AppColors.brandDeep,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Photo',
                            style: TextStyle(
                              color: AppColors.brandDeep,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _pickVideo,
                    child: Container(
                      height: 40,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppColors.brandSoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(
                            Icons.videocam_outlined,
                            size: 18,
                            color: AppColors.brandDeep,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Video',
                            style: TextStyle(
                              color: AppColors.brandDeep,
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'Keep it about work life',
                    style: TextStyle(fontSize: 12.5, color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _commChip(String label, String id) {
    final active = _selectedComm == id;
    return GestureDetector(
      onTap: () => setState(() => _selectedComm = id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.esp : AppColors.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? AppColors.esp : AppColors.line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : AppColors.ink2,
          ),
        ),
      ),
    );
  }
}
