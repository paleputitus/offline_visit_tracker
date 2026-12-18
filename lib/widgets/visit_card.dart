import 'package:material_ui/material_ui.dart';

import '../models/visit.dart';

class VisitCard extends StatelessWidget {
  const VisitCard({super.key, required this.visit});

  final Visit visit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final synced = visit.status == SyncStatus.synced;
    final color = synced ? const Color(0xff176b62) : const Color(0xff855400);
    final background = synced
        ? const Color(0xffdcf4ed)
        : const Color(0xffffedcf);
    final time = MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(visit.createdAt.toLocal()));
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    visit.shopName,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    synced ? 'Synced' : 'Pending',
                    style: TextStyle(color: color, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '$time  •  ${visit.outcome}',
              style: theme.textTheme.bodyMedium,
            ),
            if (visit.notes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(visit.notes, style: theme.textTheme.bodyLarge),
            ],
          ],
        ),
      ),
    );
  }
}
