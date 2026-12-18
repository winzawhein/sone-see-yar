import 'package:sone_see_yar/shared/models/payload.dart';

abstract interface class PagesRepository {
  Future<Payload> details(String slug, {Fields query = const {}});
}
