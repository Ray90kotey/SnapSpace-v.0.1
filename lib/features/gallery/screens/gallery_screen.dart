import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../providers/gallery_provider.dart';
import '../../spaces/providers/space_provider.dart';
import '../models/photo_model.dart';

class GalleryScreen extends ConsumerStatefulWidget {
  const GalleryScreen({super.key, required this.spaceId});
  final String spaceId;

  @override
  ConsumerState<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends ConsumerState<GalleryScreen>
    with TickerProviderStateMixin {
  String? _selectedImageUrl;
  late AnimationController _blurController;
  late Animation<double> _blurAnimation;

  @override
  void initState() {
    super.initState();
    _blurController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _blurAnimation = Tween<double>(begin: 0, end: 8).animate(
      CurvedAnimation(parent: _blurController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _blurController.dispose();
    super.dispose();
  }

  void _onPhotoTap(PhotoModel photo) {
    setState(() => _selectedImageUrl = photo.imageUrl);
    _blurController.forward();
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        context.push('/spaces/${widget.spaceId}/photo/${photo.id}');
      }
    });
  }

  void _onPhotoLongPress(PhotoModel photo) {
    // Show floating reactions
    showDialog(
      context: context,
      barrierColor: Colors.transparent,
      builder: (_) => _ReactionDialog(photo: photo),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spaceAsync = ref.watch(spaceProvider(widget.spaceId));
    final membershipAsync = ref.watch(currentMembershipProvider(widget.spaceId));

    final isAdmin = membershipAsync.value?.isAdmin ?? false;
    final photosAsync = isAdmin
        ? ref.watch(allPhotosProvider(widget.spaceId))
        : ref.watch(approvedPhotosProvider(widget.spaceId));

    return Scaffold(
      backgroundColor: AppColors.darkBg,
      extendBodyBehindAppBar: true,
      appBar: spaceAsync.when(
        data: (space) => AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Text(
            space?.name ?? 'Gallery',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
            onPressed: () => context.go('/home'),
          ),
          actions: [
            if (space != null)
              IconButton(
                icon: const Icon(Icons.qr_code_rounded, color: Colors.white),
                onPressed: () => _showQrDialog(context, space.qrData, space.joinCode),
                tooltip: 'Show QR',
              ),
            if (isAdmin)
              PopupMenuButton<String>(
                color: AppColors.darkCard,
                onSelected: (v) {
                  if (v == 'approvals') {
                    context.push('/spaces/${widget.spaceId}/approvals');
                  } else if (v == 'settings') {
                    context.push('/spaces/${widget.spaceId}/settings');
                  } else if (v == 'members') {
                    context.push('/spaces/${widget.spaceId}/members');
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'approvals', child: Text('Approvals', style: TextStyle(color: Colors.white))),
                  PopupMenuItem(value: 'members', child: Text('Members', style: TextStyle(color: Colors.white))),
                  PopupMenuItem(value: 'settings', child: Text('Settings', style: TextStyle(color: Colors.white))),
                ],
              ),
          ],
        ),
        loading: () => AppBar(backgroundColor: Colors.transparent),
        error: (_, __) => AppBar(
          backgroundColor: Colors.transparent,
          title: const Text('Gallery', style: TextStyle(color: Colors.white)),
        ),
      ),
      floatingActionButton: spaceAsync.maybeWhen(
        data: (space) =>
            space != null && !space.isClosed
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      FloatingActionButton.small(
                        heroTag: 'gallery',
                        onPressed: () =>
                            context.push('/spaces/${widget.spaceId}/camera'),
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.darkBg,
                        child: const Icon(Icons.camera_alt_outlined),
                      ),
                      const SizedBox(height: 8),
                      FloatingActionButton(
                        heroTag: 'upload',
                        onPressed: () =>
                            context.push('/spaces/${widget.spaceId}/preview',
                                extra: {'fromGallery': true}),
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.darkBg,
                        child: const Icon(Icons.add_photo_alternate_outlined),
                      ),
                    ],
                  )
                : null,
        orElse: () => null,
      ),
      body: Stack(
        children: [
          // Dynamic blur background
          if (_selectedImageUrl != null)
            AnimatedBuilder(
              animation: _blurAnimation,
              builder: (_, child) => BackdropFilter(
                filter: ImageFilter.blur(sigmaX: _blurAnimation.value, sigmaY: _blurAnimation.value),
                child: Container(
                  color: Colors.black.withOpacity(0.3),
                  child: CachedNetworkImage(
                    imageUrl: _selectedImageUrl!,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                  ),
                ),
              ),
            ),

          // Main content
          SafeArea(
            child: photosAsync.when(
              loading: () => const AppLoadingIndicator(),
              error: (e, _) => AppErrorView(message: e.toString()),
              data: (photos) {
                if (photos.isEmpty) {
                  return AppEmptyState(
                    icon: Icons.photo_library_outlined,
                    title: 'No photos yet',
                    subtitle: 'Be the first to upload a photo!',
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(approvedPhotosProvider(widget.spaceId));
                    ref.invalidate(allPhotosProvider(widget.spaceId));
                  },
                  child: _PinterestGrid(
                    photos: photos,
                    isAdmin: isAdmin,
                    onTap: _onPhotoTap,
                    onLongPress: _onPhotoLongPress,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showQrDialog(BuildContext context, String qrData, String code) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.8),
      builder: (_) => Dialog(
        backgroundColor: AppColors.darkCard,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Join this Space',
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white)),
              const SizedBox(height: 4),
              Text('Code: $code',
                  style: TextStyle(
                      color: AppColors.darkSubtext, fontSize: 14)),
              const SizedBox(height: 20),
              QrImageView(data: qrData, size: 220),
              const SizedBox(height: 16),
              Text(
                'Scan to join',
                style: TextStyle(
                    color: AppColors.darkSubtext, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PinterestGrid extends StatelessWidget {
  const _PinterestGrid({
    required this.photos,
    required this.isAdmin,
    required this.onTap,
    required this.onLongPress,
  });

  final List<PhotoModel> photos;
  final bool isAdmin;
  final void Function(PhotoModel) onTap;
  final void Function(PhotoModel) onLongPress;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.all(8),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.8,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final photo = photos[index];
                final aspectRatio = index % 3 == 0 ? 0.7 : index % 3 == 1 ? 1.2 : 0.9;
                return _PinterestTile(
                  photo: photo,
                  isAdmin: isAdmin,
                  aspectRatio: aspectRatio,
                  onTap: () => onTap(photo),
                  onLongPress: () => onLongPress(photo),
                );
              },
              childCount: photos.length,
            ),
          ),
        ),
      ],
    );
  }
}

class _PinterestTile extends StatefulWidget {
  const _PinterestTile({
    required this.photo,
    required this.isAdmin,
    required this.aspectRatio,
    required this.onTap,
    required this.onLongPress,
  });

  final PhotoModel photo;
  final bool isAdmin;
  final double aspectRatio;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  State<_PinterestTile> createState() => _PinterestTileState();
}

class _PinterestTileState extends State<_PinterestTile>
    with TickerProviderStateMixin {
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1, end: 0.95).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  void _handleTapDown() => _scaleController.forward();
  void _handleTapUp() => _scaleController.reverse();
  void _handleTapCancel() => _scaleController.reverse();

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _handleTapDown(),
      onTapUp: (_) => _handleTapUp(),
      onTapCancel: _handleTapCancel,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedBuilder(
        animation: _scaleAnimation,
        builder: (_, child) => Transform.scale(
          scale: _scaleAnimation.value,
          child: child,
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              fit: StackFit.expand,
              children: [
                CachedNetworkImage(
                  imageUrl: widget.photo.imageUrl,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => Container(color: AppColors.darkCard),
                  errorWidget: (_, __, ___) =>
                      const Icon(Icons.broken_image_outlined, color: Colors.white30),
                ),
                // Cinematic overlay
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.4),
                      ],
                    ),
                  ),
                ),
                // Status overlays
                if (widget.photo.isPending)
                  Container(
                    color: Colors.black38,
                    child: const Center(
                      child: Icon(Icons.hourglass_empty_rounded,
                          color: Colors.white, size: 24),
                    ),
                  ),
                if (widget.photo.isRejected)
                  Container(
                    color: Colors.red.withOpacity(0.4),
                    child: const Center(
                      child: Icon(Icons.close_rounded,
                          color: Colors.white, size: 24),
                    ),
                  ),
                // Floating reaction hint
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.darkCard.withOpacity(0.8),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.favorite_border,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReactionDialog extends StatelessWidget {
  const _ReactionDialog({required this.photo});
  final PhotoModel photo;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.darkCard.withOpacity(0.9),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.glassBorder),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'React to this photo',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _ReactionButton(icon: Icons.favorite, color: Colors.red),
                _ReactionButton(icon: Icons.thumb_up, color: Colors.blue),
                _ReactionButton(icon: Icons.emoji_emotions, color: Colors.yellow),
                _ReactionButton(icon: Icons.star, color: Colors.amber),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ReactionButton extends StatefulWidget {
  const _ReactionButton({required this.icon, required this.color});
  final IconData icon;
  final Color color;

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
    _bounceAnimation = Tween<double>(begin: 1, end: 1.2).animate(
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
        // TODO: Add reaction logic
        Navigator.pop(context);
      },
      child: AnimatedBuilder(
        animation: _bounceAnimation,
        builder: (_, child) => Transform.scale(
          scale: _bounceAnimation.value,
          child: child,
        ),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: widget.color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(widget.icon, color: widget.color, size: 24),
        ),
      ),
    );
  }
}
