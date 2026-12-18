import 'package:sone_see_yar/shared/models/payload.dart';

abstract interface class FavoritesRepository {
  Future<Payload> add(String listing, {Fields body = const {}});
  Future<Payload> remove(String listing, {Fields body = const {}});
  Future<Payload> mine({Fields query = const {}});
}
