import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../routing/routes.dart';
import '../../core/command_feedback.dart';
import '../../core/widgets/centered_message.dart';
import '../view_models/feed_view_model.dart';
import 'group_tile.dart';

class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen>
    with CommandFeedback<FeedScreen> {
  @override
  void initState() {
    super.initState();
    final vm = context.read<FeedViewModel>();
    watchCommand(vm.sortByDistance); // shows location problems
    watchCommand(vm.signOut);
  }

  Future<void> _openCreate() async {
    final posted = await context.push<bool>(Routes.createGroup);
    if (posted == true && mounted) {
      context.showMessage('Your study group is posted!');
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<FeedViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('StudySpot'),
        actions: [
          IconButton(
            tooltip: 'My classes',
            icon: const Icon(Icons.school_outlined),
            onPressed: () => context.push(Routes.myClasses),
          ),
          IconButton(
            tooltip: 'Account',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => context.push(Routes.account),
          ),
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: vm.signOut.execute,
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Text('Hi, ${vm.greetingName} 👋',
                style: Theme.of(context).textTheme.titleLarge),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: ListenableBuilder(
              listenable: vm.sortByDistance,
              builder: (context, _) {
                final locating = vm.sortByDistance.running;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilterChip(
                      label: const Text('My classes'),
                      selected: vm.onlyMyClasses,
                      onSelected: vm.setOnlyMyClasses,
                    ),
                    ChoiceChip(
                      label: const Text('Soonest'),
                      selected: vm.sort == FeedSort.soonest,
                      onSelected: (_) => vm.sortBySoonest(),
                    ),
                    ChoiceChip(
                      avatar: locating
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.near_me_outlined, size: 18),
                      label: Text(locating ? 'Finding you…' : 'Nearest'),
                      selected: vm.sort == FeedSort.nearest,
                      onSelected:
                          locating ? null : (_) => vm.sortByDistance.execute(),
                    ),
                  ],
                );
              },
            ),
          ),
          Expanded(child: _buildList(context, vm)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        icon: const Icon(Icons.add),
        label: const Text('New group'),
      ),
    );
  }

  Widget _buildList(BuildContext context, FeedViewModel vm) {
    if (vm.loading) return const Center(child: CircularProgressIndicator());

    if (vm.error != null) {
      return CenteredMessage(
        icon: Icons.error_outline,
        message: 'Could not load study groups.\n${vm.error!.userMessage}',
      );
    }

    if (vm.needsClasses) {
      return CenteredMessage(
        icon: Icons.school_outlined,
        message: 'You haven’t added any classes yet.',
        action: FilledButton.tonal(
          onPressed: () => context.push(Routes.myClasses),
          child: const Text('Add my classes'),
        ),
      );
    }

    final groups = vm.visibleGroups;
    if (groups.isEmpty) {
      return CenteredMessage(
        icon: Icons.menu_book_outlined,
        message: vm.onlyMyClasses
            ? 'No upcoming groups for your classes.\nTap “New group” to start one!'
            : 'No upcoming study groups.\nTap “New group” to post one!',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 96), // room for the button
      itemCount: groups.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final group = groups[i];
        return GroupTile(
          group: group,
          userId: vm.userId,
          distanceMeters: vm.distanceTo(group),
          onTap: () => context.push(Routes.groupDetails(group.id)),
        );
      },
    );
  }
}
