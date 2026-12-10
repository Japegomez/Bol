import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:meal_planner/core/locale/l10n_extension.dart';
import 'package:meal_planner/core/offline/can_edit_offline_provider.dart';
import 'package:meal_planner/features/recipes/data/recipe_assistant_repository.dart';
import 'package:meal_planner/features/regions/domain/spain_regions.dart';
import 'package:meal_planner/features/regions/presentation/recipe_origin_picker.dart';

/// What the user captured to rescue a recipe from photos.
class RecipePhotoImportInput {
  const RecipePhotoImportInput({
    required this.images,
    this.note = '',
    this.origin,
  });

  final List<RecipeAssistantImageInput> images;
  final String note;
  final RecipeOrigin? origin;
}

/// Returns the captured photos, or `null` if the sheet was dismissed.
Future<RecipePhotoImportInput?> showRecipePhotoImportSheet(
  BuildContext context,
) {
  return showModalBottomSheet<RecipePhotoImportInput>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => const _RecipePhotoImportSheet(),
  );
}

class _RecipePhotoImportSheet extends ConsumerStatefulWidget {
  const _RecipePhotoImportSheet();

  @override
  ConsumerState<_RecipePhotoImportSheet> createState() =>
      _RecipePhotoImportSheetState();
}

class _RecipePhotoImportSheetState
    extends ConsumerState<_RecipePhotoImportSheet> {
  final _noteController = TextEditingController();
  final _picker = ImagePicker();
  final List<RecipeAssistantImageInput> _images = [];
  RecipeOrigin? _origin;
  String? _error;
  bool _pickingImage = false;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  bool get _canAddImage => _images.length < maxRecipeAssistantImages;

  Future<void> _pickImage(ImageSource source) async {
    if (_pickingImage || !_canAddImage) return;
    setState(() {
      _pickingImage = true;
      _error = null;
    });

    try {
      final remaining = maxRecipeAssistantImages - _images.length;
      final files = <XFile>[];
      // Handwriting needs more resolution than a dish photo to stay legible.
      if (source == ImageSource.gallery && remaining > 1) {
        files.addAll(
          await _picker.pickMultiImage(
            maxWidth: 1600,
            imageQuality: 75,
            limit: remaining,
          ),
        );
      } else {
        final file = await _picker.pickImage(
          source: source,
          maxWidth: 1600,
          imageQuality: 75,
        );
        if (file != null) files.add(file);
      }
      if (files.isEmpty || !mounted) return;
      await _addImageFiles(files);
    } on Object {
      if (!mounted) return;
      setState(() => _error = context.l10n.recipeAssistantInvalidImage);
    } finally {
      if (mounted) setState(() => _pickingImage = false);
    }
  }

  Future<void> _addImageFiles(List<XFile> files) async {
    final remaining = maxRecipeAssistantImages - _images.length;
    String? error;
    final added = <RecipeAssistantImageInput>[];

    for (final file in files.take(remaining)) {
      final Uint8List bytes;
      try {
        bytes = await file.readAsBytes();
      } on Object {
        if (!mounted) return;
        error = context.l10n.recipeAssistantInvalidImage;
        continue;
      }
      if (!mounted) return;

      if (bytes.isEmpty) {
        error = context.l10n.recipeAssistantInvalidImage;
        continue;
      }
      if (bytes.length > maxRecipeAssistantImageBytes) {
        error = context.l10n.recipeAssistantImageTooLarge;
        continue;
      }
      added.add(
        RecipeAssistantImageInput(
          bytes: bytes,
          mimeType: imageMimeTypeForBytes(bytes),
        ),
      );
    }

    if (!mounted) return;
    setState(() {
      _images.addAll(added);
      _error = error;
    });
  }

  void _submit() {
    if (_images.isEmpty) return;
    Navigator.pop(
      context,
      RecipePhotoImportInput(
        images: List.of(_images),
        note: _noteController.text.trim(),
        origin: _origin,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final isOffline = ref.watch(isOfflineProvider);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final canPick = !isOffline && !_pickingImage && _canAddImage;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.menu_book_outlined, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.photoImportTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(l10n.photoImportDescription, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: canPick
                      ? () => _pickImage(ImageSource.camera)
                      : null,
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(l10n.photoImportTakePhoto),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: canPick
                      ? () => _pickImage(ImageSource.gallery)
                      : null,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(l10n.photoImportPickPhoto),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.photoImportPagesHint(maxRecipeAssistantImages),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (_pickingImage) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          if (_images.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 96,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _images.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) => AttachedPhotoThumb(
                  bytes: _images[index].bytes,
                  size: 88,
                  removeTooltip: l10n.remove,
                  onRemove: () => setState(() {
                    _images.removeAt(index);
                    _error = null;
                  }),
                ),
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          RecipeOriginTile(
            origin: _origin,
            onChanged: (origin) => setState(() => _origin = origin),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _noteController,
            maxLines: 3,
            minLines: 1,
            maxLength: 500,
            maxLengthEnforcement: MaxLengthEnforcement.enforced,
            decoration: InputDecoration(
              labelText: l10n.photoImportNoteLabel,
              hintText: l10n.photoImportNoteHint,
              border: const OutlineInputBorder(),
            ),
          ),
          if (isOffline) ...[
            const SizedBox(height: 8),
            Text(
              l10n.recipeAssistantOffline,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: !isOffline && !_pickingImage && _images.isNotEmpty
                ? _submit
                : null,
            icon: const Icon(Icons.auto_stories_outlined),
            label: Text(l10n.photoImportTranscribe),
          ),
        ],
      ),
    );
  }
}

class AttachedPhotoThumb extends StatelessWidget {
  const AttachedPhotoThumb({
    super.key,
    required this.bytes,
    required this.removeTooltip,
    required this.onRemove,
    this.size = 72,
  });

  final Uint8List bytes;
  final String removeTooltip;
  final VoidCallback? onRemove;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: size + 8,
      height: size + 8,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            bottom: 0,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(
                bytes,
                width: size,
                height: size,
                fit: BoxFit.cover,
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: IconButton(
              tooltip: removeTooltip,
              onPressed: onRemove,
              visualDensity: VisualDensity.compact,
              style: IconButton.styleFrom(
                backgroundColor: colorScheme.surface.withValues(alpha: 0.92),
                foregroundColor: colorScheme.onSurface,
                minimumSize: const Size(28, 28),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: EdgeInsets.zero,
                shape: const CircleBorder(),
              ),
              icon: const Icon(Icons.close, size: 16),
            ),
          ),
        ],
      ),
    );
  }
}

String imageMimeTypeForBytes(Uint8List bytes) {
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47 &&
      bytes[4] == 0x0D &&
      bytes[5] == 0x0A &&
      bytes[6] == 0x1A &&
      bytes[7] == 0x0A) {
    return 'image/png';
  }
  if (bytes.length >= 12 &&
      bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x45 &&
      bytes[10] == 0x42 &&
      bytes[11] == 0x50) {
    return 'image/webp';
  }
  if (bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xD8) {
    return 'image/jpeg';
  }
  // image_picker recompresses to JPEG by default; safe fallback.
  return 'image/jpeg';
}
