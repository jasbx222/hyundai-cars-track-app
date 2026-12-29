import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/refresh.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/car_widgets.dart';
import '../../../core/widgets/loading.dart';
import '../../../models/car.dart';
import '../../../models/enums.dart';
import '../../../providers.dart';
import '../dealer_api.dart';
import '../../../core/widgets/search_field.dart';

/// Picks one of the cars at the dealer, to sell it or to send it back.
class PickCarPage extends ConsumerStatefulWidget {
  const PickCarPage({super.key, required this.title, required this.next, this.subtitle});

  final String title;
  final String? subtitle;

  /// The page that follows, for the picked car.
  final String Function(String carId) next;

  @override
  ConsumerState<PickCarPage> createState() => _PickCarPageState();
}

class _PickCarPageState extends ConsumerState<PickCarPage> {
  String _search = '';
  String? _picked;

  @override
  Widget build(BuildContext context) => AppPage(
        title: widget.title,
        subtitle: widget.subtitle,
        bottom: [AppButton('التالي', onPressed: _picked == null ? null : () async => context.pushReplacement(widget.next(_picked!)))],
        body: PagedList<DealerCar>(
          key: ValueKey((_search, ref.watch(dataVersionProvider))),
          load: (page) => ref.read(dealerApiProvider).cars(CarTab.held, page: page, pageSize: 20, search: _search),
          header: [
            SearchField(
                onSearch: (text) => setState(() {
                      _search = text;
                      _picked = null;
                    })),
          ],
          itemBuilder: (car) {
            final free = car.status == CarStatus.atDealer;
            final amount = car.invoiceAmount;
            return Opacity(
              opacity: free ? 1 : 0.5,
              child: CarRow(
                model: car.model,
                title: car.title,
                caption: free
                    ? ['لديك ${daysAgo(car.days ?? 0)}', if (amount != null) dinars(amount)].join(' · ')
                    : 'عليها طلب مفتوح · ${shortChassis(car.chassisNumber)}',
                selected: car.id == _picked,
                onTap: free ? () => setState(() => _picked = car.id) : null,
              ),
            );
          },
          empty: CenteredMessage(icon: AppIcon.category, tone: Tone.info, title: _search.isEmpty ? 'لا توجد سيارات في معرضك' : 'لا توجد نتيجة'),
        ),
      );
}
