import '../../../../shared/widgets/public_avatar.dart';
import '../../../../core/services/session.dart';
import '../../../auth/application/controllers/current_user_controller.dart';
import '../../../chat/presentation/widgets/start_chat.dart';
import '../../../system/application/controllers/system_controller.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../l10n/strings.dart';
import '../../../../shared/widgets/action_bar.dart';
import '../../../../shared/widgets/frost.dart';
import '../../../../shared/widgets/glass/glass_buttons.dart';
import '../../../../shared/widgets/glass_background.dart';
import '../../../../shared/widgets/glass_skeleton.dart';
import '../../../../shared/widgets/page_footer.dart';
import '../../../marketplace/presentation/widgets/listing_card.dart';
import '../../application/controllers/sellers_controller.dart';

class SellersPage extends ConsumerWidget {
  const SellersPage({super.key, required this.title, required this.id});
  final String title;
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = sellersOverviewProvider(id);
    final listings = sellerItemsProvider(id);
    final profile = ref.watch(provider);
    final first = ref.watch(listings);
    final more = ref.watch(moreSellerItemsProvider(id));
    return Scaffold(
      appBar: AppBar(
        leadingWidth: 72,
        leading: const GlassBack(),
        title: Text(title),
      ),
      body: GlassBackground(
        child: profile.when(
          loading: () => const GlassSkeleton(height: 80, rows: 3),
          error: (e, _) => Center(
            child: RetryPanel(() => ref.invalidate(provider), error: e),
          ),
          data: (user) {
            final viewer = ref.watch(
              currentUserProvider.select((u) => u.value?.id),
            );
            final guest =
                ref.watch(sessionStatusProvider) == SessionStatus.guest;
            final peer = user['id']?.toString() ?? id;
            final canMessage =
                ref.watch(chatEnabledProvider) &&
                peer.isNotEmpty &&
                (guest ||
                    (viewer != null &&
                        viewer.isNotEmpty &&
                        viewer.toLowerCase() != peer.toLowerCase()));
            final count = user['active_listings_count'];
            final shop = user['shop'];
            final slug = shop?['slug']?.toString() ?? '';
            final year = DateTime.tryParse(
              user['member_since']?.toString() ?? '',
            )?.year;
            return RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(provider);
                ref.invalidate(listings);
                await AsyncValue.guard(
                  () => Future.wait<Object>([
                    ref.read(provider.future),
                    ref.read(listings.future),
                  ]),
                );
              },
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Frost(
                        radius: 22,
                        child: Column(
                          children: [
                            ListTile(
                              leading: PublicAvatar(user),
                              title: Text(user['name'] ?? '—'),
                              subtitle: Text(
                                [
                                  user['account_type_label'],
                                  if (user['phone'] case final String phone
                                      when phone.trim().isNotEmpty)
                                    phone,
                                  if (year != null)
                                    context.tr(
                                      'Member since $year',
                                      '$year မှစ၍ အဖွဲ့ဝင်',
                                      '$year 年加入',
                                    ),
                                ].nonNulls.join(' · '),
                              ),
                              trailing: user['is_verified'] == true
                                  ? const Icon(Icons.verified_outlined)
                                  : null,
                            ),
                            if (canMessage)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  4,
                                  14,
                                  14,
                                ),
                                child: StartChat.profile(peer),
                              ),
                            if (slug.isNotEmpty)
                              PressScale(
                                onTap: () => context.push(
                                  '/shops/${Uri.encodeComponent(slug)}',
                                ),
                                child: ListTile(
                                  leading: const Icon(
                                    Icons.storefront_outlined,
                                  ),
                                  title: Text(shop['name'] ?? slug),
                                  trailing: const Icon(Icons.chevron_right),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        count is int
                            ? context.tr(
                                count == 1 ? '1 listing' : '$count listings',
                                'ကြော်ငြာ $count ခု',
                                '$count 件商品',
                              )
                            : context.tr('Listings', 'ကြော်ငြာများ', '商品'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: first.when(
                      loading: () => const SliverToBoxAdapter(
                        child: GlassSkeleton(height: 160, columns: 2),
                      ),
                      error: (e, _) => SliverToBoxAdapter(
                        child: RetryPanel(
                          () => ref.invalidate(listings),
                          error: e,
                        ),
                      ),
                      data: (batch) {
                        final n = batch.items.length;
                        if (n == 0) {
                          return SliverToBoxAdapter(
                            child: Text(
                              context.tr(
                                'No listings yet',
                                'ကြော်ငြာ မရှိသေးပါ',
                                '暂无商品',
                              ),
                            ),
                          );
                        }
                        return SliverMainAxisGroup(
                          slivers: [
                            SliverGrid.builder(
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 18,
                                    mainAxisExtent:
                                        (MediaQuery.sizeOf(context).width -
                                                44) /
                                            2 /
                                            1.03 +
                                        listingCaptionHeight(context),
                                  ),
                              itemCount: n + more.extra.length,
                              itemBuilder: (_, i) => ListingCard(
                                i < n ? batch.items[i] : more.extra[i - n],
                                origin: 'seller-$id-$i',
                              ),
                            ),
                            if (more.more)
                              SliverPageFooter(
                                busy: more.busy,
                                failed: more.failed,
                                next: ref
                                    .read(moreSellerItemsProvider(id).notifier)
                                    .next,
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
