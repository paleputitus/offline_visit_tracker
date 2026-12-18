import 'package:material_ui/material_ui.dart';

import '../controllers/visit_controller.dart';
import '../widgets/visit_card.dart';
import 'log_visit_screen.dart';

class TodayVisitsScreen extends StatelessWidget {
  const TodayVisitsScreen({super.key, required this.controller});

  final VisitController controller;

  Future<void> _openForm(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LogVisitScreen(controller: controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Today’s Visits')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Log a Visit'),
      ),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final visits = controller.todayVisits;
          return RefreshIndicator(
            onRefresh: controller.reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 100),
              children: [
                Text(
                  MaterialLocalizations.of(context)
                      .formatFullDate(DateTime.now()),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            controller.online
                                ? Icons.cloud_done_outlined
                                : Icons.cloud_off_outlined,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              controller.online
                                  ? 'Internet connected'
                                  : 'Offline or checking connection',
                              style: theme.textTheme.titleSmall,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${controller.pendingCount} pending across all dates',
                      ),
                      if (controller.pendingCount > 0)
                        TextButton.icon(
                          onPressed: controller.online && !controller.syncing
                              ? () => controller.sync(force: true)
                              : null,
                          icon: const Icon(Icons.sync),
                          label: Text(
                            controller.syncing ? 'Syncing…' : 'Retry sync',
                          ),
                        ),
                    ],
                  ),
                ),
                if (controller.error != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    controller.error!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ],
                const SizedBox(height: 24),
                Text('Visits', style: theme.textTheme.headlineSmall),
                const SizedBox(height: 12),
                if (controller.loading)
                  const Center(child: CircularProgressIndicator())
                else if (visits.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Column(
                      children: [
                        Icon(
                          Icons.storefront_outlined,
                          size: 48,
                          color: theme.colorScheme.primary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'No visits today',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 6),
                        const Text('Log a visit to get started.'),
                      ],
                    ),
                  )
                else
                  ...visits.map((visit) => VisitCard(visit: visit)),
              ],
            ),
          );
        },
      ),
    );
  }
}
