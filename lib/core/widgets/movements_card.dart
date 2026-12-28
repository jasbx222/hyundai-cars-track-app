import 'package:material_ui/material_ui.dart';

import '../../models/car.dart';
import '../format/format.dart';
import '../theme/app_theme.dart';
import 'surfaces.dart';

/// What happened to one car, step by step.
class MovementsCard extends StatelessWidget {
  const MovementsCard(this.movements, {super.key});

  final List<Movement> movements;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
          const Text('حركة السيارة', style: AppText.section),
          for (final movement in movements)
            Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(movement.typeName, style: AppText.label),
                  Text([movement.route, if (movement.driverName case final driver?) 'السائق $driver'].join(' · '), style: AppText.caption),
                ]),
              ),
              Text(dayOf(movement.occurredAt), style: AppText.caption),
            ]),
        ]),
      );
}
