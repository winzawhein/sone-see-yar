import 'package:sone_see_yar/shared/models/payload.dart';

abstract interface class ProfileRepository {
  Future<Payload> me({Fields query = const {}});
  Future<Payload> update({Fields body = const {}});
  Future<Payload> deleteAccount({Fields body = const {}});
  Future<Payload> changePassword({Fields body = const {}});
  Future<Payload> sendPhoneOtp({Fields body = const {}});
  Future<Payload> verifyPhone({Fields body = const {}});
  Future<Payload> uploadAvatar({
    Fields body = const {},
    required Map<String, Upload> files,
  });
}
