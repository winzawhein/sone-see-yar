import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sone_see_yar/core/errors/app_failure.dart';
import 'package:sone_see_yar/core/extensions/payload_summary.dart';
import 'package:sone_see_yar/shared/models/payload.dart';

import '../providers/pages_providers.dart';

final pagesOverviewProvider = FutureProvider.autoDispose((ref) async {
  final result = await ref.watch(pagesRepositoryProvider).details('privacy');
  return result.summaries(['title'], ['content']);
}, retry: (_, _) => null);

class StaticPageContent {
  const StaticPageContent({
    required this.slug,
    required this.title,
    required this.content,
  });
  final String slug;
  final String title;
  final String content;
}

StaticPageContent parseStaticPage(Object? raw) {
  if (raw is! Fields) throw const AppFailure(FailureKind.invalidResponse);
  final slug = raw['slug'];
  final title = raw['title'];
  final content = raw['content'];
  if (slug is! String || title is! String || content is! String) {
    throw const AppFailure(FailureKind.invalidResponse);
  }
  return StaticPageContent(slug: slug, title: title, content: content);
}

final staticPageProvider =
    FutureProvider.autoDispose.family<StaticPageContent, String>((ref, slug) async {
  final payload = await ref.watch(pagesRepositoryProvider).details(slug);
  return parseStaticPage(payload.data);
}, retry: (_, _) => null);
