import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../gallery/providers/gallery_provider.dart';
import '../../spaces/providers/space_provider.dart';
import '../services/upload_service.dart';

class PreviewScreen extends ConsumerStatefulWidget {
  const PreviewScreen({
    super.key,
    required this.spaceId,
    required this.extra,
  });

  final String spaceId;
  final Map<String, dynamic> extra;

  @override
  ConsumerState<PreviewScreen> createState() => _PreviewScreenState();
}

class _PreviewScreenState extends ConsumerState<PreviewScreen> {
  final _captionController = TextEditingController();
  File? _file;
  bool _pickingImage = false;

  @override
  void initState() {
    super.initState();
    final path = widget.extra['filePath'] as String?;
    if (path != null) {
      _file = File(path);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) => _pickFromGallery());
    }
  }

  Future<void> _pickFromGallery() async {
    setState(() => _pickingImage = true);
    final picker = ImagePicker();
    final picked =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 90);
    if (picked != null) {
      setState(() => _file = File(picked.path));
    } else if (mounted) {
      context.pop();
    }
    setState(() => _pickingImage = false);
  }

  Future<void> _upload() async {
    if (_file == null) return;

    final space = await ref.read(spaceRepositoryProvider).getSpace(widget.spaceId);
    if (space == null) return;

    final compressed =
        await UploadService.instance.compressImage(_file!) ?? _file!;

    await ref.read(uploadPhotoNotifierProvider.notifier).upload(
          file: compressed,
          spaceId: widget.spaceId,
          approvalRequired: space.approvalRequired,
          caption: _captionController.text.trim().isEmpty
              ? null
              : _captionController.text.trim(),
        );

    final state = ref.read(uploadPhotoNotifierProvider);
    if (mounted) {
      if (state.hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: ${state.error}')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(space.approvalRequired
                ? 'Uploaded! Waiting for approval.'
                : 'Photo uploaded successfully!'),
            backgroundColor: AppColors.success,
          ),
        );
        context.go('/spaces/${widget.spaceId}/gallery');
      }
    }
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLoading = ref.watch(uploadPhotoNotifierProvider).isLoading;

    if (_pickingImage) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('Preview', style: TextStyle(color: Colors.white)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white),
          onPressed: () => context.pop(),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _file != null
                ? Image.file(_file!, fit: BoxFit.contain)
                : const Center(
                    child: Icon(Icons.photo, color: Colors.white54, size: 80),
                  ),
          ),
          Container(
            color: Colors.black87,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            child: Column(
              children: [
                AppTextField(
                  label: 'Caption (optional)',
                  hint: 'Add a caption...',
                  controller: _captionController,
                  prefixIcon: Icons.notes_outlined,
                ),
                const SizedBox(height: 16),
                AppButton(
                  label: 'Upload Photo',
                  onPressed: _file != null ? _upload : null,
                  loading: isLoading,
                  icon: Icons.cloud_upload_outlined,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
