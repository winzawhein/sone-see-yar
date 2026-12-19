import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';
import 'package:sone_see_yar/shared/providers/language.dart';

import '../../domain/entities/static_page.dart';
import '../../domain/repositories/pages_repository.dart';
import '../providers/pages_providers.dart';

typedef StaticPageContent = StaticPage;

final pagesOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(pagesRepositoryProvider).details('privacy');
  return result.summaries(['title'], ['content']);
}, retry: (_, _) => null);

StaticPage parseStaticPage(Object? raw) => StaticPage.fromJson(raw);

final staticPageProvider =
    FutureProvider.autoDispose.family<StaticPage, String>((ref, slug) async {
      ref.watch(languageProvider);
      return ref.watch(pagesRepositoryProvider).fetchPage(slug);
    }, retry: (_, _) => null);

final pagesProvider = staticPageProvider;
