import 'package:sone_see_yar/app/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:sone_see_yar/core/services/taps.dart';
import 'package:sone_see_yar/l10n/strings.dart';
import 'package:sone_see_yar/shared/widgets/frost.dart';

import '../../application/controllers/search_controller.dart';

import 'package:sone_see_yar/features/marketplace/presentation/widgets/store_filters.dart';

class ListingSearch extends StatelessWidget {
  const ListingSearch({super.key, this.editable = false});
  final bool editable;

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    final hint = context.tr(
      'Search products and services...',
      'ပစ္စည်းနှင့် ဝန်ဆောင်မှုများ ရှာရန်',
    );
    final style = TextStyle(fontSize: 13, color: palette.muted);
    return Frost(
      blur: 10,
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: editable ? null : tap(() => context.push('/search')),
              child: SizedBox(
                height: 48,
                child: Row(
                  children: [
                    const SizedBox(width: 16),
                    Icon(LucideIcons.search, size: 20, color: palette.ink),
                    const SizedBox(width: 9),
                    Expanded(
                      child: editable
                          ? _SearchInput(hint: hint, style: style)
                          : Text(
                              hint,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: style,
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: context.tr('Filters', 'စစ်ထုတ်ရန်'),
            style: IconButton.styleFrom(
              backgroundColor: const Color(0x165576bc),
            ),
            onPressed: tap(() {
              FocusScope.of(context).unfocus();
              showFilters(context);
            }),
            icon: Icon(
              LucideIcons.slidersHorizontal,
              size: 20,
              color: palette.ink,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

class _SearchInput extends ConsumerStatefulWidget {
  const _SearchInput({required this.hint, required this.style});
  final String hint;
  final TextStyle style;
  @override
  ConsumerState<_SearchInput> createState() => _SearchInputState();
}

class _SearchInputState extends ConsumerState<_SearchInput> {
  final controller = TextEditingController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(searchTermProvider, (_, term) {
      if (term.isEmpty) controller.clear();
    });
    return Row(
      children: [
        Expanded(
          child: TextField(
            autofocus: true,
            controller: controller,
            textInputAction: TextInputAction.search,
            onSubmitted: (text) =>
                tap(() => ref.read(searchTermProvider.notifier).submit(text))(),
            decoration: InputDecoration.collapsed(
              hintText: widget.hint,
              hintStyle: widget.style,
            ),
          ),
        ),
        ValueListenableBuilder(
          valueListenable: controller,
          builder: (_, value, _) => value.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: MaterialLocalizations.of(context)
                      .deleteButtonTooltip,
                  onPressed: tap(() {
                    controller.clear();
                    ref.read(searchTermProvider.notifier).submit('');
                  }),
                  icon: const Icon(LucideIcons.x, size: 18),
                ),
        ),
      ],
    );
  }
}
