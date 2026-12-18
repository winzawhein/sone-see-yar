import 'package:sone_see_yar/shared/models/payload.dart';

abstract interface class CategoriesRepository {
  Future<Payload> all({Fields query = const {}});
  Future<Payload> details(String id, {Fields query = const {}});
}
