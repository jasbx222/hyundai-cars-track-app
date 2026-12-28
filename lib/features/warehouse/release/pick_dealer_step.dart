import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/format/format.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_page.dart';
import '../../../core/widgets/loading.dart';
import '../../../core/widgets/menu.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/step_bar.dart';
import '../../../core/widgets/surfaces.dart';
import '../../../models/warehouse.dart';
import '../../../providers.dart';
import 'release_draft.dart';

class PickDealerStep extends ConsumerStatefulWidget {
  const PickDealerStep(this.draft, {super.key, required this.onNext});

  final ReleaseDraft draft;
  final VoidCallback onNext;

  @override
  ConsumerState<PickDealerStep> createState() => _PickDealerStepState();
}

class _PickDealerStepState extends ConsumerState<PickDealerStep> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final picked = widget.draft.dealer;
    return AppPage(
      title: 'إخراج سيارة',
      subtitle: 'الخطوة 1 من 3 · التاجر',
      bottom: [AppButton('التالي', onPressed: picked == null ? null : () async => widget.onNext())],
      body: PagedList<DealerChoice>(
        key: ValueKey(_search),
        load: (page) => ref.read(warehouseApiProvider).dealers(search: _search, page: page),
        header: [
          const StepBar(step: 1),
          SearchField(hint: 'رقم أو اسم التاجر', initial: _search, onSearch: (text) => setState(() => _search = text)),
        ],
        itemBuilder: (dealer) => _DealerRow(dealer, selected: dealer.id == picked?.id, onTap: () => widget.draft.dealer = dealer),
        footer: _search.isEmpty ? null : (count) => Text(resultCount(count), style: AppText.caption),
        empty: CenteredMessage(icon: AppIcon.store, title: _search.isEmpty ? 'لا يوجد تجار' : 'لا توجد نتيجة'),
      ),
    );
  }
}

class _DealerRow extends StatelessWidget {
  const _DealerRow(this.dealer, {required this.selected, required this.onTap});

  final DealerChoice dealer;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        inMutuallyExclusiveGroup: true,
        checked: selected,
        child: AppCard(
          onTap: onTap,
          fill: selected ? AppColors.soft : AppColors.card,
          rim: selected ? AppColors.primary : AppColors.rim,
          child: Row(spacing: 12, children: [
            NameMark(dealer.name),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(dealer.name, style: AppText.label, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(['تاجر رقم ${dealer.number}', ?dealer.city].join(' · '), style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
              ]),
            ),
            RadioMark(selected: selected),
          ]),
        ),
      );
}
