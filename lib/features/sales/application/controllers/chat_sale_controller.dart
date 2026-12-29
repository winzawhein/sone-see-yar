import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/session.dart';
import '../../../chat/application/controllers/chat_controller.dart';
import '../../../marketplace/application/controllers/storefront.dart';
import '../../../marketplace/application/providers.dart';
import '../../../my_listings/application/controllers/my_listings_controller.dart';
import '../../../my_listings/application/providers/my_listings_providers.dart';
import '../../../profile/application/controllers/profile_controller.dart';
import '../../domain/entities/chat_sale.dart';
import '../providers/sales_providers.dart';

final selectedSaleProvider = NotifierProvider.autoDispose
    .family<SelectedSale, String?, Object>(SelectedSale.new);

class SelectedSale extends Notifier<String?> {
  SelectedSale(Object scope);
  @override
  String? build() {
    ref.watch(sessionTokenProvider);
    return null;
  }

  void select(String id) => state = id;
}

final chatSaleProvider = AsyncNotifierProvider.autoDispose
    .family<ChatSaleController, ChatSale, SaleKey>(
      ChatSaleController.new,
      retry: (_, _) => null,
    );

class ChatSaleController extends AsyncNotifier<ChatSale> {
  ChatSaleController(this.key);
  final SaleKey key;
  bool _writing = false;
  @override
  Future<ChatSale> build() async {
    ref.watch(sessionTokenProvider);
    final payload = await ref
        .watch(salesRepositoryProvider)
        .status(key.chat, query: {'listing_id': key.listing});
    final sale = ChatSale.parse(payload.object);
    if (ref.mounted &&
        sale.phase == SalePhase.confirmed &&
        state.value?.phase != SalePhase.confirmed) {
      _refreshConfirmedSale();
    }
    return sale;
  }

  void _refreshConfirmedSale() {
    final active = myListingsProvider(MyListingTab.public);
    if (ref.exists(active)) {
      ref.read(active.notifier).removeSold(key.listing);
    }
    ref.invalidate(myListingsCountsProvider);
    ref.invalidate(active);
    ref.invalidate(myListingsProvider(MyListingTab.sold));
    ref.invalidate(myListingsProvider(MyListingTab.purchased));
    ref.invalidate(profileOverviewProvider);
    ref.invalidate(featuredProvider);
    ref.invalidate(listingsProvider);
    ref.invalidate(detailsProvider(key.listing));
  }

  Future<bool> submit(SalePhase intent) async {
    if (_writing ||
        state.isLoading ||
        state.value?.phase != intent ||
        (intent != SalePhase.request && intent != SalePhase.confirm)) {
      return false;
    }
    _writing = true;
    final generation = ref;
    final link = ref.keepAlive();
    final repo = ref.read(salesRepositoryProvider);
    final body = {'listing_id': key.listing};
    state = const AsyncLoading();
    try {
      final result = intent == SalePhase.request
          ? await repo.request(key.chat, body: body)
          : await repo.confirm(key.chat, body: body);
      if (!generation.mounted) return false;
      final sale = ChatSale.parse(result.object);
      state = AsyncData(sale);
      ref.invalidate(threadProvider(key.chat));
      ref.invalidate(inboxProvider);
      if (sale.phase == SalePhase.confirmed) {
        _refreshConfirmedSale();
      } else {
        ref.invalidate(myListingsProvider);
      }
      return true;
    } catch (error, stack) {
      if (generation.mounted) state = AsyncError(error, stack);
      return false;
    } finally {
      _writing = false;
      link.close();
    }
  }
}
