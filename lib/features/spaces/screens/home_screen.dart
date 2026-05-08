import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/loading_indicator.dart';
import '../../payments/providers/subscription_provider.dart';
import '../../payments/models/subscription_plan.dart';
import '../providers/space_provider.dart';
import '../models/space_model.dart';
import '../widgets/space_card.dart';
import '../../auth/providers/auth_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _query = '';

  static const Color _background = Color(0xFF0B0B0C);
  static const Color _cardBg = Color(0xFF1C1C1F);
  static const Color _accentGold = Color(0xFFF4C542);
  static const Color _accentTeal = Color(0xFF1FA39A);
  static const Color _textPrimary = Colors.white;
  static const Color _textSecondary = Color(0xFFB3B3B3);

  List<SpaceModel> _filter(List<SpaceModel> spaces) {
    if (_query.isEmpty) return spaces;
    final q = _query.toLowerCase();
    return spaces
        .where((s) =>
            s.name.toLowerCase().contains(q) ||
            s.location.toLowerCase().contains(q))
        .toList();
  }

  void _onCreateTap(SnapPlan plan, List<SpaceModel> spaces) {
    if (spaces.length >= plan.maxSpaces) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: _cardBg,
          title: Text('Upgrade to create more', style: TextStyle(color: _textPrimary)),
          content: Text(
            'Your plan is limited to ${plan.maxSpaces} spaces.\n'
            'Upgrade to Creator to host unlimited spaces.',
            style: TextStyle(color: _textSecondary),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Not now', style: TextStyle(color: _accentTeal))),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                context.push('/paywall');
              },
              style: ElevatedButton.styleFrom(backgroundColor: _accentGold, foregroundColor: _background),
              child: const Text('Upgrade'),
            ),
          ],
        ),
      );
      return;
    }
    context.push('/spaces/create');
  }

  @override
  Widget build(BuildContext context) {
    final spacesAsync = ref.watch(userSpacesProvider);
    final user = ref.watch(authStateProvider).value;
    final planAsync = ref.watch(currentPlanProvider);
    final plan = planAsync.value ?? SnapPlan.free;

    return Scaffold(
      backgroundColor: _background,
      floatingActionButton: FloatingActionButton(
        onPressed: () => spacesAsync.maybeWhen(
          data: (spaces) => _onCreateTap(plan, spaces),
          orElse: () {},
        ),
        backgroundColor: _accentGold,
        foregroundColor: _background,
        elevation: 8,
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _GreetingSection(user: user),
            ),
            SliverToBoxAdapter(
              child: spacesAsync.when(
                data: (spaces) => _RecentlyActiveCarousel(spaces: spaces.take(5).toList()),
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),
            ),
            SliverToBoxAdapter(
              child: _SearchBar(onChanged: (v) => setState(() => _query = v)),
            ),
            SliverToBoxAdapter(
              child: plan == SnapPlan.free
                ? _UpgradeBanner(onTap: () => context.push('/paywall'))
                : const SizedBox.shrink(),
            ),
            SliverFillRemaining(
              child: spacesAsync.when(
                loading: () => const AppLoadingIndicator(),
                error: (e, _) => AppErrorView(message: e.toString()),
                data: (spaces) {
                  final filtered = _filter(spaces);
                  if (filtered.isEmpty) {
                    return AppEmptyState(
                      icon: Icons.photo_library_outlined,
                      title: _query.isEmpty
                          ? 'No spaces yet'
                          : 'No results for "$_query"',
                      subtitle: _query.isEmpty
                          ? 'Create or join a space to get started.'
                          : null,
                      action: _query.isEmpty
                          ? () => _onCreateTap(plan, spaces)
                          : null,
                      actionLabel: _query.isEmpty ? 'Create Space' : null,
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: () async => ref.invalidate(userSpacesProvider),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, i) {
                        final space = filtered[i];
                        final repo = ref.read(spaceRepositoryProvider);
                        return FutureBuilder(
                          future: repo.getMembership(space.id, user?.uid ?? ''),
                          builder: (_, snap) {
                            final role = snap.data?.role ?? 'member';
                            return SpaceCard(
                              space: space,
                              role: role,
                              onTap: () => context.push('/spaces/${space.id}/gallery'),
                            );
                          },
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GreetingSection extends StatelessWidget {
  const _GreetingSection({required this.user});
  final dynamic user;

  @override
  Widget build(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'Good morning' : hour < 18 ? 'Good afternoon' : 'Good evening';
    final name = user?.displayName?.split(' ').first ?? 'Creator';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$greeting, $name',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Ready to capture and share moments?',
            style: TextStyle(
              color: const Color(0xFFB3B3B3),
              fontSize: 16,
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentlyActiveCarousel extends StatelessWidget {
  const _RecentlyActiveCarousel({required this.spaces});
  final List<SpaceModel> spaces;

  @override
  Widget build(BuildContext context) {
    if (spaces.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Text(
            'Recently Active',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        SizedBox(
          height: 140,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: spaces.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              final space = spaces[i];
              return Container(
                width: 120,
                decoration: BoxDecoration(
                  color: const Color(0xFF1C1C1F),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.3),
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
                      if (space.coverImageUrl != null)
                        Image.network(
                          space.coverImageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: const Color(0xFF1C1C1F),
                            child: const Icon(Icons.photo, color: Colors.white30),
                          ),
                        )
                      else
                        Container(
                          color: const Color(0xFF1C1C1F),
                          child: const Icon(Icons.photo, color: Colors.white30),
                        ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.7),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              space.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              space.location,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.7),
                                fontSize: 12,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.onChanged});
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: TextField(
        onChanged: onChanged,
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: 'Search your spaces...',
          hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.5)),
          prefixIcon: Icon(Icons.search, color: Colors.white.withValues(alpha: 0.7)),
          filled: true,
          fillColor: const Color(0xFF1C1C1F),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: const Color(0xFFF4C542).withValues(alpha: 0.5), width: 1),
          ),
        ),
      ),
    );
  }
}

class _UpgradeBanner extends StatelessWidget {
  const _UpgradeBanner({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1C1F),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFF4C542).withValues(alpha: 0.3)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFF4C542).withValues(alpha: 0.1),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFF4C542).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.auto_awesome_rounded,
                  color: Color(0xFFF4C542), size: 20),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Unlock unlimited spaces & AI features',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF4C542),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Upgrade',
                style: TextStyle(
                  color: Color(0xFF0B0B0C),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
