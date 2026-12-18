import 'package:sone_see_yar/shared/models/payload.dart';

abstract interface class MyListingsRepository {
  Future<Payload> mine({Fields query = const {}});
  Future<Payload> publish({
    Fields body = const {},
    required Map<String, Upload> files,
    required String idempotencyKey,
    Map<String, StreamUpload> streams = const {},
    void Function(int, int)? progress,
  });
  Future<Payload> details(String id, {Fields query = const {}});
  Future<Payload> update(String id, {Fields body = const {}});
  Future<Payload> remove(String id, {Fields body = const {}});
  Future<Payload> uploadImage(
    String listingId, {
    Fields body = const {},
    required Map<String, Upload> files,
  });
  Future<Payload> reorderImages(String listing, {Fields body = const {}});
  Future<Payload> deleteImage(
    String listingId,
    String id, {
    Fields body = const {},
  });
  Future<Payload> submit(String listing, {Fields body = const {}});
  Future<Payload> markSold(String listing, {Fields body = const {}});
  Future<Payload> deactivate(String listing, {Fields body = const {}});
  Future<Payload> activate(String listing, {Fields body = const {}});
}
