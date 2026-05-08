import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/loading_indicator.dart';
import '../../../core/widgets/custom_button.dart';
import '../providers/space_provider.dart';
import '../../../core/constants/app_constants.dart';

class SpaceSettingsScreen extends ConsumerWidget {
  const SpaceSettingsScreen({super.key, required this.spaceId});
  final String spaceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spaceAsync = ref.watch(spaceProvider(spaceId));
    final repo = ref.read(spaceRepositoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Space Settings'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => context.pop(),
        ),
      ),
      body: spaceAsync.when(
        loading: () => const AppLoadingIndicator(),
        error: (e, _) => AppErrorView(message: e.toString()),
        data: (space) {
          if (space == null) {
            return const AppEmptyState(title: 'Space not found');
          }
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _Section(
                title: 'Join Code & QR',
                child: Column(
                  children: [
                    Center(
                      child: QrImageView(data: space.qrData, size: 180),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: Text(
                        'Code: ${space.joinCode}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 4,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _Section(
                title: 'Access Control',
                child: Column(
                  children: [
                    _SettingTile(
                      title: 'Require upload approval',
                      subtitle: 'Review photos before they appear in gallery',
                      value: space.approvalRequired,
                      onChanged: (v) => repo.updateSpaceSettings(
                          spaceId, {'approvalRequired': v}),
                    ),
                    const Divider(height: 1),
                    _JoinModeTile(
                      current: space.joinMode,
                      onChanged: (v) => repo.updateSpaceSettings(
                          spaceId, {'joinMode': v}),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _Section(
                title: 'Space Status',
                child: space.isClosed
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'This space is closed. No new joins or uploads are accepted.',
                            style: TextStyle(
                                color: AppColors.textSecondary, fontSize: 13),
                          ),
                          const SizedBox(height: 14),
                          AppButton(
                            label: 'Reopen Space',
                            onPressed: () =>
                                repo.reopenSpace(spaceId),
                            variant: AppButtonVariant.outlined,
                            icon: Icons.lock_open_outlined,
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Closing this space will prevent new members from joining and block new uploads.',
                            style: TextStyle(
                                color: AppColors.textSecondary, fontSize: 13),
                          ),
                          const SizedBox(height: 14),
                          AppButton(
                            label: 'Close Space',
                            onPressed: () =>
                                _confirmClose(context, ref),
                            variant: AppButtonVariant.danger,
                            icon: Icons.lock_outline,
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _confirmClose(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Close this space?'),
        content: const Text(
            'No new members or uploads will be accepted. You can reopen it later.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Close Space',
                style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(spaceRepositoryProvider).closeSpace(spaceId);
    }
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ],
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  const _SettingTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w500)),
              Text(subtitle,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textSecondary)),
            ],
          ),
        ),
        Switch(value: value, onChanged: onChanged, activeColor: AppColors.primary),
      ],
    );
  }
}

class _JoinModeTile extends StatelessWidget {
  const _JoinModeTile({required this.current, required this.onChanged});
  final String current;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Join mode',
                    style: TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w500)),
                Text('Who can join this space',
                    style: TextStyle(
                        fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
          DropdownButton<String>(
            value: current,
            underline: const SizedBox(),
            items: const [
              DropdownMenuItem(value: 'open', child: Text('Open')),
              DropdownMenuItem(value: 'request', child: Text('Request')),
              DropdownMenuItem(
                  value: 'inviteOnly', child: Text('Invite Only')),
            ],
            onChanged: (v) => v != null ? onChanged(v) : null,
          ),
        ],
      ),
    );
  }
}
