import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/session.dart';
import '../../../auth/application/controllers/current_user_controller.dart';
import '../../../auth/domain/entities/current_user.dart';
import '../../domain/repositories/notifications_repository.dart';
import '../providers/notifications_providers.dart';

final unreadCountProvider = NotifierProvider<UnreadCountController, int>(
  UnreadCountController.new,
);

class UnreadCountController extends Notifier<int> {
  @override
  int build() {
    ref.listen<AsyncValue<CurrentUser?>>(currentUserProvider, (previous, next) {
      final user = next.value;
      final previousUser = previous?.value;
      if (user != null) {
        if (previousUser == null ||
            previousUser.id != user.id ||
            previousUser.unreadNotifications != user.unreadNotifications) {
          state = _clamp(user.unreadNotifications);
        }
      } else if (next is AsyncData<CurrentUser?>) {
        state = 0;
      }
    });
    ref.listen<SessionState>(sessionProvider, (previous, next) {
      if (!next.isAuthenticated) state = 0;
    });
    final initial = ref.read(currentUserProvider).value;
    return initial == null ? 0 : _clamp(initial.unreadNotifications);
  }

  void seed(int value) => state = _clamp(value);

  Future<void> refresh() async {
    if (ref.read(sessionTokenProvider) == null) return;
    try {
      final count = await ref
          .read(notificationsRepositoryProvider)
          .fetchUnreadCount();
      if (ref.mounted) state = _clamp(count);
    } catch (_) {
      /* Keep the last known unread count. */
    }
  }

  void setCount(int value) => state = _clamp(value);

  void decrement([int amount = 1]) {
    final next = state - amount;
    state = next < 0 ? 0 : next;
  }

  void restore(int value) => setCount(value);

  static int _clamp(int value) => value < 0 ? 0 : value;
}
