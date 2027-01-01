import 'package:sone_see_yar/shared/models/payload.dart';

import '../../../../core/services/image_picker_service.dart';
import '../../../../core/utils/dto_parse.dart';
import '../../../auth/data/models/auth_dtos.dart';
import '../../../auth/domain/entities/current_user.dart';
import '../entities/profile_overview.dart';

abstract interface class ProfileRepository {
  Future<Payload> linkGoogle(String firebaseIdToken);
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

/// Typed helpers layered on the legacy payload contract so existing test
/// fakes keep working.
extension ProfileRepositoryTyped on ProfileRepository {
  Future<CurrentUser> fetchCurrentUser() async {
    final payload = await me();
    return AuthDtos.currentUser(payload.data);
  }

  Future<ProfileMutation<CurrentUser>> updateProfile(
    ProfileUpdateInput input,
  ) async {
    final payload = await update(body: input.toJson());
    return ProfileMutation(
      data: AuthDtos.currentUser(payload.data),
      message: payload.message,
    );
  }

  Future<ProfileMutation<CurrentUser>> uploadAvatarImage(
    PickedImage image,
  ) async {
    final payload = await uploadAvatar(
      files: {'image': (name: image.name, bytes: image.bytes)},
    );
    return ProfileMutation(
      data: AuthDtos.currentUser(payload.data),
      message: payload.message,
    );
  }

  Future<ProfileMutation<void>> changePasswordFields({
    required String currentPassword,
    required String newPassword,
    required String confirmation,
  }) async {
    final payload = await changePassword(
      body: {
        'current_password': currentPassword,
        'password': newPassword,
        'password_confirmation': confirmation,
      },
    );
    return ProfileMutation(data: null, message: payload.message);
  }

  Future<PhoneOtpChallenge> sendPhoneChangeOtp(String phone) async {
    final payload = await sendPhoneOtp(body: {'phone': phone});
    final map = asMap(payload.data, 'phone otp');
    return PhoneOtpChallenge(
      phone: asOptionalString(map, 'phone') ?? phone,
      expiresIn: asOptionalInt(map, 'expires_in') ?? 300,
      resendAfter: asOptionalInt(map, 'resend_after') ?? 60,
    );
  }

  Future<ProfileMutation<CurrentUser>> verifyPhoneChange({
    required String phone,
    required String code,
  }) async {
    final payload = await verifyPhone(body: {'phone': phone, 'code': code});
    return ProfileMutation(
      data: AuthDtos.currentUser(payload.data),
      message: payload.message,
    );
  }

  Future<ProfileMutation<void>> deleteAccountWithPassword(
    String password,
  ) async {
    final payload = await deleteAccount(body: {'password': password});
    return ProfileMutation(data: null, message: payload.message);
  }
}
