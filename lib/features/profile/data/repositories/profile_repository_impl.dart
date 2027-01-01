import 'package:sone_see_yar/shared/models/payload.dart';
import 'package:sone_see_yar/core/network/api_endpoints.dart';
import 'package:sone_see_yar/core/network/remote_source.dart';

import '../../domain/repositories/profile_repository.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  const ProfileRepositoryImpl(this.remote);
  final RemoteSource remote;
  @override
  Future<Payload> linkGoogle(String firebaseIdToken) => remote.send(
    ApiEndpoint.profileGoogle,
    body: {'id_token': firebaseIdToken},
  );
  @override
  Future<Payload> me({Fields query = const {}}) =>
      remote.send(ApiEndpoint.profileMe, segments: [], query: query);
  @override
  Future<Payload> update({Fields body = const {}}) =>
      remote.send(ApiEndpoint.profileUpdate, segments: [], body: body);
  @override
  Future<Payload> deleteAccount({Fields body = const {}}) =>
      remote.send(ApiEndpoint.profileDeleteAccount, segments: [], body: body);
  @override
  Future<Payload> changePassword({Fields body = const {}}) =>
      remote.send(ApiEndpoint.profileChangePassword, segments: [], body: body);
  @override
  Future<Payload> sendPhoneOtp({Fields body = const {}}) =>
      remote.send(ApiEndpoint.profileSendPhoneOtp, segments: [], body: body);
  @override
  Future<Payload> verifyPhone({Fields body = const {}}) =>
      remote.send(ApiEndpoint.profileVerifyPhone, segments: [], body: body);
  @override
  Future<Payload> uploadAvatar({
    Fields body = const {},
    required Map<String, Upload> files,
  }) => remote.send(
    ApiEndpoint.profileUploadAvatar,
    segments: [],
    body: body,
    files: files,
  );
}
