import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/models/batch.dart';
import '../../../../shared/models/payload.dart';
import '../../../../shared/providers/pagination.dart';
import '../../../marketplace/domain/entities/catalog.dart';
import '../../../marketplace/data/models/catalog_dto.dart';
import '../providers/sellers_providers.dart';

final sellersOverviewProvider = FutureProvider.autoDispose
    .family<Fields, String>(
      (ref, id) async =>
          (await ref.watch(sellersRepositoryProvider).details(id)).object,
      retry: (_, _) => null,
    );

Future<Batch<Listing>> _listings(Ref ref, String seller, int page) async {
  final data = await ref
      .read(sellersRepositoryProvider)
      .listings(seller, query: {'page': page});
  return (
    items: data.rows.map((row) => row.toListing()).toList(),
    pages: data.meta['last_page'] as int? ?? 1,
  );
}

final sellerItemsProvider = FutureProvider.autoDispose
    .family<Batch<Listing>, String>(
      (ref, id) => _listings(ref, id, 1),
      retry: (_, _) => null,
    );
final moreSellerItemsProvider = NotifierProvider.autoDispose
    .family<MoreSellerItems, PageState<Listing>, String>(MoreSellerItems.new);

class MoreSellerItems extends Pagination<Listing> {
  MoreSellerItems(this.seller);
  final String seller;
  @override
  Batch<Listing>? first() => ref.watch(sellerItemsProvider(seller)).value;
  @override
  Future<Batch<Listing>> fetch(int page) => _listings(ref, seller, page);
  @override
  String id(Listing item) => item.id;
}
