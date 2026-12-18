import '../../../../core/errors/app_failure.dart';
import '../../../../shared/models/payload.dart';
import '../../domain/entities/credentials.dart';

abstract final class LoginDto {
  static Fields request(Credentials input) => {
    'phone': input.phone.trim(),
    'password': input.password,
    'device_name': input.device,
  };
  static String token(Payload response) {
    if (response.data case {'access_token': String value}
        when value.isNotEmpty) {
      return value;
    }
    throw const AppFailure(FailureKind.invalidResponse);
  }
}
