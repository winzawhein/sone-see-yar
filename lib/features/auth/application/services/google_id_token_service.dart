import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../../core/config/environment.dart';
import '../../../../core/errors/app_failure.dart';

/// Obtains a Firebase ID token for a Google account.
///
/// The backend exchanges this token for an application session through
/// `POST /auth/google`.
abstract interface class GoogleIdTokenService {
  /// Returns the Firebase ID token, or `null` when the user cancels.
  Future<String?> obtainFirebaseIdToken();
}

class FirebaseGoogleIdTokenService implements GoogleIdTokenService {
  FirebaseGoogleIdTokenService({FirebaseAuth? auth})
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;
  Future<void>? _googleInitialized;

  static const _unavailable = AppFailure(
    FailureKind.forbidden,
    code: 'GOOGLE_SIGN_IN_UNAVAILABLE',
  );
  static const _failed = AppFailure(
    FailureKind.unauthorized,
    code: 'GOOGLE_SIGN_IN_FAILED',
  );

  @override
  Future<String?> obtainFirebaseIdToken() async {
    try {
      if (kIsWeb) return await _signInWithWebPopup();
      final mobile =
          defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS;
      if (!mobile) throw _unavailable;

      final google = GoogleSignIn.instance;
      await (_googleInitialized ??= google.initialize(
        clientId:
            defaultTargetPlatform == TargetPlatform.iOS &&
                Environment.googleIosClientId.isNotEmpty
            ? Environment.googleIosClientId
            : null,
        serverClientId: Environment.googleServerClientId.isNotEmpty
            ? Environment.googleServerClientId
            : null,
      ));
      if (!google.supportsAuthenticate()) throw _unavailable;
      final account = await google.authenticate();
      final googleIdToken = account.authentication.idToken;
      if (googleIdToken == null || googleIdToken.isEmpty) throw _failed;
      final credential = GoogleAuthProvider.credential(idToken: googleIdToken);
      final userCredential = await _auth.signInWithCredential(credential);
      final token = await userCredential.user?.getIdToken();
      if (token == null || token.isEmpty) throw _failed;
      return token;
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled ||
          error.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      throw _failed;
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw _failed;
    }
  }

  Future<String?> _signInWithWebPopup() async {
    try {
      final credential = await _auth.signInWithPopup(GoogleAuthProvider());
      final token = await credential.user?.getIdToken();
      if (token == null || token.isEmpty) throw _failed;
      return token;
    } on FirebaseAuthException catch (error) {
      if (error.code == 'popup-closed-by-user' ||
          error.code == 'cancelled-popup-request') {
        return null;
      }
      throw _failed;
    } on AppFailure {
      rethrow;
    } catch (_) {
      throw _failed;
    }
  }
}
