import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../storage/token_store.dart';

final tokenStoreProvider = Provider((ref) => const TokenStore());
final sessionProvider = NotifierProvider<Session, String?>(Session.new);

class Session extends Notifier<String?> {
  @override
  String? build() => null;
  Future<void> restore() async {
    state = await ref.read(tokenStoreProvider).read();
  }

  Future<void> save(String token) async {
    await ref.read(tokenStoreProvider).save(token);
    state = token;
  }

  Future<void> clear() async {
    final store = ref.read(tokenStoreProvider);
    state = null;
    await store.save(null);
  }
}
