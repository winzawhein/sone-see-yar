import 'package:sone_see_yar/shared/models/payload.dart';

import '../entities/static_page.dart';

abstract interface class PagesRepository {
  Future<Payload> details(String slug, {Fields query = const {}});
}

extension PagesRepositoryTyped on PagesRepository {
  Future<StaticPage> fetchPage(String slug) async {
    final payload = await details(slug);
    return StaticPage.fromJson(payload.data);
  }
}
