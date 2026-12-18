import '../entities/credentials.dart';
import '../repositories/auth_repository.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/validators/credentials.dart';

class SignIn {
  const SignIn(this.repository);
  final AuthRepository repository;
  Future<String> call(Credentials input) async {
    if (!validCredentials(input.phone, input.password)) {
      throw const AppFailure(FailureKind.validation);
    }
    return repository.login(input);
  }
}
