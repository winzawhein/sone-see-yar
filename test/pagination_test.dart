import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sone_see_yar/shared/models/batch.dart';
import 'package:sone_see_yar/shared/providers/pagination.dart';

class _Pages extends Pagination<String> {
  int visits = 0;
  bool fail = true;
  @override
  Batch<String> first() => (items: ['a', 'b'], pages: 3);
  @override
  String id(String item) {
    visits++;
    return item;
  }

  @override
  Future<Batch<String>> fetch(int page) async {
    if (fail) {
      fail = false;
      throw StateError('offline');
    }
    return (items: page == 2 ? ['b', 'c', 'c'] : ['a', 'c', 'd'], pages: 3);
  }
}

void main() {
  test(
    'pagination indexes each row once across retries and resets on refresh',
    () async {
      final provider = NotifierProvider<_Pages, PageState<String>>(_Pages.new);
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final pages = c.read(provider.notifier);
      await pages.next();
      expect(c.read(provider).failed, isTrue);
      await Future.wait([pages.next(), pages.next()]);
      expect(c.read(provider).extra, ['c']);
      expect(pages.visits, 5);
      await pages.next();
      expect(c.read(provider).extra, ['c', 'd']);
      expect(pages.visits, 8);
      expect(c.read(provider).more, isFalse);
      c.invalidate(provider);
      final refreshed = c.read(provider.notifier)..fail = false;
      await refreshed.next();
      expect(c.read(provider).extra, ['c']);
    },
  );
}
