import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/photo_repository.dart';
import '../models/photo_model.dart';
import '../models/reaction_model.dart';
import '../../auth/providers/auth_provider.dart';

final photoRepositoryProvider = Provider<PhotoRepository>((ref) {
  return PhotoRepository();
});

final approvedPhotosProvider =
    StreamProvider.family<List<PhotoModel>, String>((ref, spaceId) {
  return ref.watch(photoRepositoryProvider).watchApprovedPhotos(spaceId);
});

final allPhotosProvider =
    StreamProvider.family<List<PhotoModel>, String>((ref, spaceId) {
  return ref.watch(photoRepositoryProvider).watchAllPhotos(spaceId);
});

final pendingPhotosProvider =
    StreamProvider.family<List<PhotoModel>, String>((ref, spaceId) {
  return ref.watch(photoRepositoryProvider).watchPendingPhotos(spaceId);
});

final userReactionProvider =
    FutureProvider.family<ReactionModel?, ({String spaceId, String photoId})>(
        (ref, args) async {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return null;
  return ref
      .read(photoRepositoryProvider)
      .getUserReaction(args.spaceId, args.photoId, user.uid);
});

class UploadPhotoNotifier extends StateNotifier<AsyncValue<PhotoModel?>> {
  UploadPhotoNotifier(this._repo, this._ref)
      : super(const AsyncValue.data(null));

  final PhotoRepository _repo;
  final Ref _ref;

  Future<PhotoModel?> upload({
    required File file,
    required String spaceId,
    required bool approvalRequired,
    String? caption,
  }) async {
    final user = _ref.read(authStateProvider).value;
    if (user == null) return null;

    final userName = user.displayName ?? 'Unknown';

    state = const AsyncValue.loading();
    PhotoModel? result;
    state = await AsyncValue.guard(() async {
      result = await _repo.uploadPhoto(
        file: file,
        spaceId: spaceId,
        uploadedBy: user.uid,
        uploaderName: userName,
        approvalRequired: approvalRequired,
        caption: caption,
      );
      return result;
    });
    return result;
  }
}

final uploadPhotoNotifierProvider =
    StateNotifierProvider<UploadPhotoNotifier, AsyncValue<PhotoModel?>>((ref) {
  return UploadPhotoNotifier(ref.watch(photoRepositoryProvider), ref);
});

class ReactionNotifier extends StateNotifier<AsyncValue<void>> {
  ReactionNotifier(this._repo, this._userId)
      : super(const AsyncValue.data(null));

  final PhotoRepository _repo;
  final String _userId;

  Future<void> react({
    required String spaceId,
    required String photoId,
    required String type,
    ReactionModel? existing,
  }) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      if (existing != null && existing.type == type) {
        await _repo.removeReaction(
          spaceId: spaceId,
          photoId: photoId,
          userId: _userId,
          existingType: existing.type,
        );
      } else {
        await _repo.setReaction(
          spaceId: spaceId,
          photoId: photoId,
          userId: _userId,
          type: type,
          existing: existing,
        );
      }
    });
  }
}

final reactionNotifierProvider =
    StateNotifierProvider<ReactionNotifier, AsyncValue<void>>((ref) {
  final user = ref.watch(authStateProvider).value;
  return ReactionNotifier(ref.watch(photoRepositoryProvider), user?.uid ?? '');
});

class ModerationNotifier extends StateNotifier<AsyncValue<void>> {
  ModerationNotifier(this._repo) : super(const AsyncValue.data(null));

  final PhotoRepository _repo;

  Future<void> approve(String spaceId, String photoId) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
        () => _repo.updatePhotoStatus(spaceId, photoId, 'approved'));
  }

  Future<void> reject(String spaceId, String photoId) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
        () => _repo.updatePhotoStatus(spaceId, photoId, 'rejected'));
  }

  Future<void> delete(String spaceId, String photoId,
      {String? imageUrl}) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
        () => _repo.deletePhoto(spaceId, photoId, imageUrl: imageUrl));
  }
}

final moderationNotifierProvider =
    StateNotifierProvider<ModerationNotifier, AsyncValue<void>>((ref) {
  return ModerationNotifier(ref.watch(photoRepositoryProvider));
});
