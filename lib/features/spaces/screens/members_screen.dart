import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../providers/space_provider.dart';
import '../models/member_model.dart';
import '../../auth/providers/auth_provider.dart';
import '../../profile/providers/profile_provider.dart';
import '../../auth/models/user_model.dart';
import '../../../core/constants/app_constants.dart';

class MembersScreen extends ConsumerWidget {
  const MembersScreen({super.key, required this.spaceId});
  final String spaceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membersAsync = ref.watch(membersProvider(spaceId));
    final currentUser = ref.watch(authStateProvider).value;
    final myMembershipAsync = ref.watch(currentMembershipProvider(spaceId));
    final isAdmin = myMembershipAsync.value?.isAdmin ?? false;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Members'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: membersAsync.when(
        loading: () => const AppLoadingIndicator(),
        error: (e, _) => AppErrorView(message: e.toString()),
        data: (members) {
          final active = members
              .where((m) => m.status == AppConstants.statusActive)
              .toList()
            ..sort((a, b) {
              const order = ['host', 'admin', 'member'];
              return order.indexOf(a.role).compareTo(order.indexOf(b.role));
            });
          final pending = members
              .where((m) => m.status == AppConstants.statusPending)
              .toList();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (pending.isNotEmpty && isAdmin) ...[
                _SectionHeader(title: 'Pending Requests (${pending.length})'),
                const SizedBox(height: 8),
                ...pending.map((m) => _MemberTile(
                      key: ValueKey(m.userId),
                      member: m,
                      spaceId: spaceId,
                      isMe: m.userId == currentUser?.uid,
                      canManage: isAdmin,
                      isPending: true,
                    )),
                const SizedBox(height: 20),
              ],
              _SectionHeader(title: 'Active Members (${active.length})'),
              const SizedBox(height: 8),
              ...active.map((m) => _MemberTile(
                    key: ValueKey(m.userId),
                    member: m,
                    spaceId: spaceId,
                    isMe: m.userId == currentUser?.uid,
                    canManage: isAdmin && m.userId != currentUser?.uid && !m.isHost,
                    isPending: false,
                  )),
            ],
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      );
}

class _MemberTile extends ConsumerWidget {
  const _MemberTile({
    super.key,
    required this.member,
    required this.spaceId,
    required this.isMe,
    required this.canManage,
    required this.isPending,
  });

  final MemberModel member;
  final String spaceId;
  final bool isMe;
  final bool canManage;
  final bool isPending;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileRepo = ref.read(profileRepositoryProvider);
    final spaceRepo = ref.read(spaceRepositoryProvider);

    return FutureBuilder<UserModel?>(
      future: profileRepo.fetchUser(member.userId),
      builder: (_, snap) {
        final user = snap.data;
        final name = user?.fullName ?? '…';
        final initials = user?.initials ?? '?';

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.primary.withOpacity(0.12),
                backgroundImage:
                    user?.photoUrl != null ? NetworkImage(user!.photoUrl!) : null,
                child: user?.photoUrl == null
                    ? Text(initials,
                        style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 14))
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isMe ? '$name (you)' : name,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        _Badge(
                          label:
                              member.role[0].toUpperCase() + member.role.substring(1),
                          color: member.role == 'host'
                              ? AppColors.primary
                              : member.role == 'admin'
                                  ? AppColors.secondary
                                  : AppColors.textSecondary,
                        ),
                        if (isPending) ...[
                          const SizedBox(width: 6),
                          const _Badge(label: 'Pending', color: AppColors.warning),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              if (canManage && isPending) ...[
                IconButton(
                  icon: const Icon(Icons.check_circle_outline,
                      color: AppColors.success, size: 22),
                  tooltip: 'Approve',
                  onPressed: () => spaceRepo.updateMemberStatus(
                      spaceId, member.userId, AppConstants.statusActive),
                ),
                IconButton(
                  icon: const Icon(Icons.cancel_outlined,
                      color: AppColors.error, size: 22),
                  tooltip: 'Reject',
                  onPressed: () => spaceRepo.removeMember(spaceId, member.userId),
                ),
              ] else if (canManage) ...[
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    final newRole = v == 'makeAdmin'
                        ? AppConstants.roleAdmin
                        : AppConstants.roleMember;
                    if (v == 'remove') {
                      await spaceRepo.removeMember(spaceId, member.userId);
                    } else {
                      await spaceRepo.joinSpace(
                        spaceId: spaceId,
                        userId: member.userId,
                        role: newRole,
                        status: AppConstants.statusActive,
                      );
                    }
                  },
                  itemBuilder: (_) => [
                    if (member.role == AppConstants.roleMember)
                      const PopupMenuItem(value: 'makeAdmin', child: Text('Make Admin')),
                    if (member.role == AppConstants.roleAdmin)
                      const PopupMenuItem(
                          value: 'makeMember', child: Text('Demote to Member')),
                    const PopupMenuItem(
                      value: 'remove',
                      child: Text('Remove',
                          style: TextStyle(color: AppColors.error)),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 11, fontWeight: FontWeight.w600, color: color)),
    );
  }
}
