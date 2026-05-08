import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/space_repository.dart';
import '../models/space_model.dart';
import '../models/member_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../core/constants/app_constants.dart';

final spaceRepositoryProvider = Provider<SpaceRepository>((ref) {
  return SpaceRepository();
});

final userSpacesProvider = StreamProvider<List<SpaceModel>>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.when(
    data: (user) {
      if (user == null) return const Stream.empty();
      return ref.watch(spaceRepositoryProvider).watchUserSpaces(user.uid);
    },
    loading: () => const Stream.empty(),
    error: (_, __) => const Stream.empty(),
  );
});

final spaceProvider =
    StreamProvider.family<SpaceModel?, String>((ref, spaceId) {
  return ref.watch(spaceRepositoryProvider).watchSpace(spaceId);
});

final membersProvider =
    StreamProvider.family<List<MemberModel>, String>((ref, spaceId) {
  return ref.watch(spaceRepositoryProvider).watchMembers(spaceId);
});

final currentMembershipProvider =
    FutureProvider.family<MemberModel?, String>((ref, spaceId) async {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return null;
  return ref.read(spaceRepositoryProvider).getMembership(spaceId, user.uid);
});

class CreateSpaceNotifier extends StateNotifier<AsyncValue<SpaceModel?>> {
  CreateSpaceNotifier(this._repo, this._userId)
      : super(const AsyncValue.data(null));

  final SpaceRepository _repo;
  final String _userId;

  Future<SpaceModel?> create({
    required String name,
    String? description,
    File? coverImage,
    required DateTime eventDate,
    required String location,
    required bool approvalRequired,
    required String joinMode,
  }) async {
    state = const AsyncValue.loading();
    SpaceModel? result;
    state = await AsyncValue.guard(() async {
      result = await _repo.createSpace(
        name: name,
        description: description,
        coverImage: coverImage,
        eventDate: eventDate,
        location: location,
        approvalRequired: approvalRequired,
        joinMode: joinMode,
        hostId: _userId,
      );
      return result;
    });
    return result;
  }
}

final createSpaceNotifierProvider =
    StateNotifierProvider<CreateSpaceNotifier, AsyncValue<SpaceModel?>>((ref) {
  final user = ref.watch(authStateProvider).value;
  return CreateSpaceNotifier(
    ref.watch(spaceRepositoryProvider),
    user?.uid ?? '',
  );
});

class JoinSpaceNotifier extends StateNotifier<AsyncValue<void>> {
  JoinSpaceNotifier(this._repo, this._userId)
      : super(const AsyncValue.data(null));

  final SpaceRepository _repo;
  final String _userId;

  Future<String?> joinByCode(String code) async {
    state = const AsyncValue.loading();
    String? errorMsg;
    try {
      final space = await _repo.findByJoinCode(code.trim().toUpperCase());
      if (space == null) {
        errorMsg = 'No space found with this code.';
        state = AsyncValue.error(errorMsg, StackTrace.current);
        return errorMsg;
      }
      if (space.isClosed) {
        errorMsg = 'This space is closed and no longer accepting new members.';
        state = AsyncValue.error(errorMsg, StackTrace.current);
        return errorMsg;
      }

      final existing = await _repo.getMembership(space.id, _userId);
      if (existing != null && existing.isActive) {
        state = const AsyncValue.data(null);
        return null;
      }

      String status;
      if (space.joinMode == AppConstants.joinModeInviteOnly) {
        errorMsg = 'This space is invite-only. Ask the host for an invite.';
        state = AsyncValue.error(errorMsg, StackTrace.current);
        return errorMsg;
      } else if (space.joinMode == AppConstants.joinModeRequest) {
        status = AppConstants.statusPending;
      } else {
        status = AppConstants.statusActive;
      }

      await _repo.joinSpace(
        spaceId: space.id,
        userId: _userId,
        role: AppConstants.roleMember,
        status: status,
      );

      state = const AsyncValue.data(null);
      return null;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      return e.toString();
    }
  }
}

final joinSpaceNotifierProvider =
    StateNotifierProvider<JoinSpaceNotifier, AsyncValue<void>>((ref) {
  final user = ref.watch(authStateProvider).value;
  return JoinSpaceNotifier(
    ref.watch(spaceRepositoryProvider),
    user?.uid ?? '',
  );
});
