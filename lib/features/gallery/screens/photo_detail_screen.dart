import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:share_plus/share_plus.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/helpers.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../providers/gallery_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../spaces/providers/space_provider.dart';
import '../models/photo_model.dart';
import '../../../core/constants/app_constants.dart';

class PhotoDetailScreen extends ConsumerStatefulWidget {
  const PhotoDetailScreen({
    super.key,
    required this.spaceId,
    required this.photoId,
  });

  final String spaceId;
  final String photoId;

  @override
  ConsumerState<PhotoDetailScreen> createState() => _PhotoDetailScreenState();
}

class _PhotoDetailScreenState extends ConsumerState<PhotoDetailScreen>
    with TickerProviderStateMixin {
  late AnimationController _fadeController;
  bool _showControls = true;
  bool _showReactions = false;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) {
      _fadeController.reverse();
    } else {
      _fadeController.forward();
    }
  }

  void _toggleReactions() {
    setState(() => _showReactions = !_showReactions);
  }

  @override
  Widget build(BuildContext context) {
    final photosAsync = ref.watch(allPhotosProvider(widget.spaceId));
    final membershipAsync = ref.watch(currentMembershipProvider(widget.spaceId));
    final isAdmin = membershipAsync.value?.isAdmin ?? false;
    final user = ref.watch(authStateProvider).value;

    return photosAsync.when(
      loading: () => const Scaffold(body: AppLoadingIndicator()),
      error: (e, _) =>
          Scaffold(body: AppErrorView(message: e.toString())),
      data: (photos) {
        final photo = photos.where((p) => p.id == widget.photoId).firstOrNull;
        if (photo == null) {
          return const Scaffold(
            body: AppEmptyState(title: 'Photo not found'),
          );
        }

        return Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            fit: StackFit.expand,
            children: [
              // Blurred backdrop
              BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                child: Container(
                  color: Colors.black.withOpacity(0.8),
                ),
              ),

              // Main image with gestures
              GestureDetector(
                onTap: _toggleControls,
                onLongPress: _toggleReactions,
                onLongPressEnd: (_) => _toggleReactions(),
                child: InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 4.0,
                  child: Center(
                    child: Hero(
                      tag: 'photo_${photo.id}',
                      child: CachedNetworkImage(
                        imageUrl: photo.imageUrl,
                        fit: BoxFit.contain,
                        placeholder: (_, __) => const AppLoadingIndicator(),
                        errorWidget: (_, __, ___) => const Icon(
                          Icons.broken_image,
                          color: Colors.white30,
                          size: 64,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Floating controls
              AnimatedOpacity(
                opacity: _showControls ? 1 : 0,
                duration: const Duration(milliseconds: 200),
                child: SafeArea(
                  child: Column(
                    children: [
                      // Top bar
                      Container(
                        margin: const EdgeInsets.all(16),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.darkCard.withOpacity(0.8),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppColors.glassBorder),
                        ),
                        child: Row(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
                              onPressed: () => context.pop(),
                            ),
                            const Spacer(),
                            IconButton(
                              icon: const Icon(Icons.share_outlined, color: Colors.white),
                              onPressed: () => _share(photo),
                            ),
                            IconButton(
                              icon: const Icon(Icons.download_outlined, color: Colors.white),
                              onPressed: () => _download(context, photo),
                            ),
                            if (isAdmin || photo.uploadedBy == user?.uid)
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.white),
                                onPressed: () => _confirmDelete(context, ref, photo, isAdmin),
                              ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      // Bottom metadata sheet
                      _CinematicBottomSheet(
                        photo: photo,
                        spaceId: widget.spaceId,
                        userId: user?.uid ?? '',
                        ref: ref,
                      ),
                    ],
                  ),
                ),
              ),

              // Floating reaction bubbles
              if (_showReactions)
                _FloatingReactions(
                  photo: photo,
                  spaceId: widget.spaceId,
                  ref: ref,
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _share(PhotoModel photo) async {
    await Share.share(photo.imageUrl, subject: 'Photo from SnapSpace');
  }

  Future<void> _download(BuildContext context, PhotoModel photo) async {
    final status = await Permission.storage.request();
    if (!status.isGranted) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Storage permission required to download')),
        );
      }
      return;
    }

    try {
      final dir = await getApplicationDocumentsDirectory();
      final path = '${dir.path}/snapspace_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await Dio().download(photo.imageUrl, path);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Photo saved!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download failed: $e')),
        );
      }
    }
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref,
      PhotoModel photo, bool isAdmin) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.8),
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.darkCard,
        title: const Text('Delete photo?', style: TextStyle(color: Colors.white)),
        content: const Text(
          'This will permanently remove the photo from the space.',
          style: TextStyle(color: AppColors.darkSubtext),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: AppColors.secondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await ref.read(moderationNotifierProvider.notifier).delete(
        widget.spaceId,
        photo.id,
        imageUrl: photo.imageUrl,
      );
      if (context.mounted) context.pop();
    }
  }
}

class _CinematicBottomSheet extends ConsumerWidget {
  const _CinematicBottomSheet({
    required this.photo,
    required this.spaceId,
    required this.userId,
    required this.ref,
  });

  final PhotoModel photo;
  final String spaceId;
  final String userId;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reactionAsync = ref.watch(userReactionProvider(
        (spaceId: spaceId, photoId: photo.id)));

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.darkCard.withOpacity(0.9),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.glassBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with uploader and time
          Row(
            children: [
              if (photo.uploaderName != null)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        photo.uploaderName!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        AppHelpers.formatRelativeTime(photo.uploadedAt),
                        style: TextStyle(
                          color: AppColors.darkSubtext,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  '${photo.reactionsCount} reactions',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),

          // Caption
          if (photo.caption != null && photo.caption!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              photo.caption!,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ],

          // Reactions
          const SizedBox(height: 16),
          reactionAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (existing) => Row(
              children: [
                AppConstants.reactionLike,
                AppConstants.reactionLove,
                AppConstants.reactionFire,
              ]
                  .map((type) => _ReactionButton(
                        type: type,
                        isActive: existing?.type == type,
                        onTap: () => ref
                            .read(reactionNotifierProvider.notifier)
                            .react(
                              spaceId: spaceId,
                              photoId: photo.id,
                              type: type,
                              existing: existing,
                            ),
                      ))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReactionButton extends StatefulWidget {
  const _ReactionButton({
    required this.type,
    required this.isActive,
    required this.onTap,
  });

  final String type;
  final bool isActive;
  final VoidCallback onTap;

  @override
  State<_ReactionButton> createState() => _ReactionButtonState();
}

class _ReactionButtonState extends State<_ReactionButton>
    with TickerProviderStateMixin {
  late AnimationController _bounceController;
  late Animation<double> _bounceAnimation;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _bounceAnimation = Tween<double>(begin: 1, end: 1.3).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.elasticOut),
    );
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        _bounceController.forward().then((_) => _bounceController.reverse());
        widget.onTap();
      },
      child: AnimatedBuilder(
        animation: _bounceAnimation,
        builder: (_, child) => Transform.scale(
          scale: _bounceAnimation.value,
          child: child,
        ),
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: widget.isActive
                ? AppColors.primary.withOpacity(0.2)
                : AppColors.darkCard.withOpacity(0.5),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: widget.isActive ? AppColors.primary : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Text(
            AppHelpers.reactionEmoji(widget.type),
            style: const TextStyle(fontSize: 20),
          ),
        ),
      ),
    );
  }
}

class _FloatingReactions extends ConsumerWidget {
  const _FloatingReactions({
    required this.photo,
    required this.spaceId,
    required this.ref,
  });

  final PhotoModel photo;
  final String spaceId;
  final WidgetRef ref;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reactionAsync = ref.watch(userReactionProvider(
        (spaceId: spaceId, photoId: photo.id)));

    return reactionAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (existing) => Stack(
        children: [
          AppConstants.reactionLike,
          AppConstants.reactionLove,
          AppConstants.reactionFire,
        ].asMap().entries.map((entry) {
          final index = entry.key;
          final type = entry.value;
          final angle = (index * 120.0) - 60.0; // Spread around center
          final distance = 100.0;

          return Positioned(
            left: MediaQuery.of(context).size.width / 2 + distance * angle / 180 * 3.14 * 0.5 - 30,
            top: MediaQuery.of(context).size.height / 2 - 30,
            child: _FloatingReactionBubble(
              type: type,
              isActive: existing?.type == type,
              onTap: () => ref
                  .read(reactionNotifierProvider.notifier)
                  .react(
                    spaceId: spaceId,
                    photoId: photo.id,
                    type: type,
                    existing: existing,
                  ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _FloatingReactionBubble extends StatefulWidget {
  const _FloatingReactionBubble({
    required this.type,
    required this.isActive,
    required this.onTap,
  });

  final String type;
  final bool isActive;
  final VoidCallback onTap;

  @override
  State<_FloatingReactionBubble> createState() => _FloatingReactionBubbleState();
}

class _FloatingReactionBubbleState extends State<_FloatingReactionBubble>
    with TickerProviderStateMixin {
  late AnimationController _floatController;
  late Animation<double> _floatAnimation;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    _floatAnimation = Tween<double>(begin: 0, end: 10).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _floatAnimation,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, -_floatAnimation.value),
          child: child,
        ),
        child: Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: widget.isActive
                ? AppColors.primary.withOpacity(0.3)
                : AppColors.darkCard.withOpacity(0.8),
            shape: BoxShape.circle,
            border: Border.all(
              color: widget.isActive ? AppColors.primary : AppColors.glassBorder,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Text(
              AppHelpers.reactionEmoji(widget.type),
              style: const TextStyle(fontSize: 24),
            ),
          ),
        ),
      ),
    );
  }
}