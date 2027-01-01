import '../../application/controllers/unified_search.dart';

import 'dart:async';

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
  const ListingSearch({
    super.key,
    this.editable = false,
    this.kind = SearchKind.posts,
    this.autofocus = true,
  });
  final SearchKind kind;
  final bool editable;
  final bool autofocus;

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
                          ? _SearchInput(
                              hint: hint,
                              style: style,
                              autofocus: autofocus,
                            )
                          : _HomeHint(hint: hint, style: style),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (editable && kind != SearchKind.sellers) ...[
            IconButton(
              tooltip: context.tr('Filters', 'စစ်ထုတ်ရန်'),
              style: IconButton.styleFrom(
                backgroundColor: const Color(0x165576bc),
              ),
              onPressed: tap(() {
                FocusScope.of(context).unfocus();
                if (kind == SearchKind.shops) {
                  showRegions(context);
                } else {
                  showFilters(context);
                }
              }),
              icon: Icon(
                LucideIcons.slidersHorizontal,
                size: 20,
                color: palette.ink,
              ),
            ),
            const SizedBox(width: 4),
          ],
        ],
      ),
    );
  }
}

class _HomeHint extends StatefulWidget {
  const _HomeHint({required this.hint, required this.style});
  final String hint;
  final TextStyle style;

  @override
  State<_HomeHint> createState() => _HomeHintState();
}

class _HomeHintState extends State<_HomeHint>
    with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  )..addStatusListener(_onStatus);
  Timer? _delay;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled ||
        ModalRoute.isCurrentOf(context) == false) {
      _delay?.cancel();
      _delay = null;
      _motion.reset();
    } else if (!_motion.isAnimating && _delay == null) {
      _schedule(const Duration(seconds: 2));
    }
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      _schedule(const Duration(seconds: 10));
    }
  }

  void _schedule(Duration pause) {
    _delay = Timer(pause, () {
      _delay = null;
      _motion.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _delay?.cancel();
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 14),
    child: ClipRect(
      child: AnimatedBuilder(
        animation: _motion,
        child: Text(
          widget.hint,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: widget.style,
        ),
        builder: (_, child) {
          if (!_motion.isAnimating) {
            return Align(alignment: Alignment.centerLeft, child: child);
          }
          final progress = Curves.easeInOutSine.transform(_motion.value);
          return Stack(
            fit: StackFit.expand,
            children: [
              for (final lane in [0, 1])
                ExcludeSemantics(
                  excluding: lane == 1,
                  child: FractionalTranslation(
                    translation: Offset(lane - progress, 0),
                    child: Align(alignment: Alignment.centerLeft, child: child),
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}

class _SearchInput extends ConsumerStatefulWidget {
  const _SearchInput({
    required this.hint,
    required this.style,
    required this.autofocus,
  });
  final bool autofocus;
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
            autofocus: widget.autofocus,
            controller: controller,
            textInputAction: TextInputAction.search,
            onChanged: (text) {
              if (text.isEmpty) {
                ref.read(searchTermProvider.notifier).submit('');
              }
            },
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
