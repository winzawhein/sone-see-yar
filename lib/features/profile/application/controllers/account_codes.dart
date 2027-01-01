import '../../domain/repositories/profile_repository.dart';

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/remote_source.dart';
import '../../../../core/services/session.dart';
import '../../../auth/application/controllers/current_user_controller.dart';
import '../providers/profile_providers.dart';
import 'profile_controller.dart';

typedef Challenge = ({bool deletion, String email});
typedef CodeState = ({bool sent, int wait, bool busy, Object? error});
final accountCodeProvider = NotifierProvider.autoDispose
    .family<AccountCodes, CodeState, Challenge>(AccountCodes.new);

class AccountCodes extends Notifier<CodeState> {
  AccountCodes(this.key);
  final Challenge key;
  Timer? _timer;
  @override
  CodeState build() {
    ref.watch(sessionTokenProvider);
    ref.onDispose(() => _timer?.cancel());
    return (sent: false, wait: 0, busy: false, error: null);
  }

  Future<String?> run([String? code]) async {
    final generation = ref;
    final deletion = key.deletion;
    if (state.busy || (code == null && state.wait > 0)) return null;
    if (code != null &&
        (!state.sent || !RegExp(r'^[0-9]{6}$').hasMatch(code))) {
      return null;
    }
    state = (sent: state.sent, wait: state.wait, busy: true, error: null);
    try {
      final api = ref.read(remoteSourceProvider);
      if (code == null) {
        final result = await api.send(
          deletion ? ApiEndpoint.deletionSend : ApiEndpoint.emailSend,
        );
        if (!generation.mounted) return null;
        final data = result.data;
        final seconds = data is Map
            ? int.tryParse('${data["resend_after"]}') ?? 60
            : 60;
        state = (sent: true, wait: seconds, busy: false, error: null);
        _timer?.cancel();
        _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (!generation.mounted) {
            timer.cancel();
            return;
          }
          if (state.wait <= 1) timer.cancel();
          state = (
            sent: true,
            wait: (state.wait - 1).clamp(0, 3600),
            busy: state.busy,
            error: state.error,
          );
        });
        return null;
      }
      final result = await api.send(
        deletion ? ApiEndpoint.deletionVerify : ApiEndpoint.emailVerify,
        body: {'code': code},
      );
      if (!generation.mounted) return null;
      String? token;
      if (deletion) {
        final raw = result.object['confirmation_token'];
        if (raw is! String || raw.trim().isEmpty) throw const FormatException();
        token = raw;
      } else {
        final user = await ref
            .read(profileRepositoryProvider)
            .fetchCurrentUser();
        if (!generation.mounted) return null;
        ref.read(currentUserProvider.notifier).updateUser(user);
        ref.invalidate(profileOverviewProvider);
      }
      if (generation.mounted) {
        _timer?.cancel();
        state = (sent: false, wait: 0, busy: false, error: null);
      }
      return token;
    } catch (e) {
      if (generation.mounted) {
        state = (sent: state.sent, wait: state.wait, busy: false, error: e);
      }
      return null;
    }
  }
}
