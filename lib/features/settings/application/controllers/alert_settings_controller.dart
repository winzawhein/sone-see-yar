import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../../core/services/session.dart';
import '../../../../shared/providers/language.dart';
import '../../../notifications/application/controllers/unread_count_controller.dart';
import '../../../notifications/presentation/utils/alerts_copy.dart';
import '../../domain/entities/alert_settings.dart';
import '../../domain/repositories/settings_repository.dart';
import '../providers/settings_providers.dart';

class AlertSettingsState {
  const AlertSettingsState({
    required this.settings,
    this.saving = false,
    this.error,
    this.message,
  });

  final AlertSettings settings;
  final bool saving;
  final String? error;
  final String? message;

  bool get marketing => settings.marketing;

  AlertSettingsState copyWith({
    AlertSettings? settings,
    bool? saving,
    String? error,
    bool clearError = false,
    String? message,
    bool clearMessage = false,
  }) => AlertSettingsState(
    settings: settings ?? this.settings,
    saving: saving ?? this.saving,
    error: clearError ? null : (error ?? this.error),
    message: clearMessage ? null : (message ?? this.message),
  );
}

final alertSettingsControllerProvider =
    AsyncNotifierProvider.autoDispose<
      AlertSettingsController,
      AlertSettingsState
    >(AlertSettingsController.new, retry: (_, _) => null);

class AlertSettingsController extends AsyncNotifier<AlertSettingsState> {
  @override
  Future<AlertSettingsState> build() async {
    ref.watch(languageProvider);
    final token = ref.watch(sessionTokenProvider);
    if (token == null) {
      throw const AppFailure(FailureKind.unauthorized, status: 401);
    }
    final settings = await ref
        .watch(settingsRepositoryProvider)
        .fetchAlertSettings();
    unawaited(ref.read(unreadCountProvider.notifier).refresh());
    return AlertSettingsState(settings: settings);
  }

  Future<bool> setMarketing(bool value) async {
    final current = state.value;
    if (current == null || current.saving) return false;
    if (current.marketing == value) return true;
    final previous = current.settings;
    final locale = ref.read(languageProvider);
    state = AsyncData(
      current.copyWith(
        settings: previous.copyWith(marketing: value),
        saving: true,
        clearError: true,
        clearMessage: true,
      ),
    );
    try {
      final result = await ref
          .read(settingsRepositoryProvider)
          .saveAlertSettings(value);
      if (!ref.mounted) return true;
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(
          settings: result.settings,
          saving: false,
          message: result.message != null && result.message!.isNotEmpty
              ? result.message
              : alertsText(locale, 'settings.saved'),
          clearError: true,
        ),
      );
      return true;
    } on AppFailure catch (error) {
      if (!ref.mounted) return false;
      final latest = state.value ?? current;
      final server = error.fieldMessage ?? error.message;
      state = AsyncData(
        latest.copyWith(
          settings: previous,
          saving: false,
          error: server != null && server.isNotEmpty
              ? server
              : alertsText(locale, 'settings.save_failed'),
          clearMessage: true,
        ),
      );
      return false;
    } catch (_) {
      if (!ref.mounted) return false;
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(
          settings: previous,
          saving: false,
          error: alertsText(locale, 'settings.save_failed'),
          clearMessage: true,
        ),
      );
      return false;
    }
  }
}
