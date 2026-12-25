// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:opennutritracker/physiqueos/features/cloud_backup/domain/cloud_failure.dart';

/// Asks Google for access to the files this app made in the user's Drive.
abstract class DriveAccess {
  /// A key to Drive for about an hour. Without [ask] nothing is shown, and it
  /// is null when Google wants to ask the user first. Null for [email] lets the
  /// user choose the account.
  Future<String?> token({String? email, required bool ask});

  /// For a [token] that Drive refused: the next one is new.
  Future<void> forget(String token);

  /// Lets the user choose the account the next time. The permission itself
  /// stays, as it is what lets the app see the backups it made before.
  Future<void> signOut();
}

/// Google's own window on Android. Google knows the app by its name and the
/// key it is signed with, so there is no id or secret in the app.
class GoogleDriveAccess implements DriveAccess {
  /// Only files this app made. It cannot see anything else in the Drive.
  static const scope = 'https://www.googleapis.com/auth/drive.file';

  const GoogleDriveAccess();

  GoogleSignInPlatform get _google => GoogleSignInPlatform.instance;

  @override
  Future<String?> token({String? email, required bool ask}) async {
    try {
      final data = await _google.clientAuthorizationTokensForScopes(
        ClientAuthorizationTokensForScopesParameters(
          request: AuthorizationRequestDetails(
            scopes: const [scope],
            userId: null,
            email: email,
            promptIfUnauthorized: ask,
          ),
        ),
      );
      return data?.accessToken;
    } on GoogleSignInException catch (e) {
      throw CloudFailure(problemOf(e), 'Google: ${e.code.name}');
    }
  }

  @override
  Future<void> forget(String token) => _google.clearAuthorizationToken(
    ClearAuthorizationTokenParams(accessToken: token),
  );

  @override
  Future<void> signOut() => _google.signOut(const SignOutParams());

  /// The message has the number of Google Play services, such as
  /// `16: [28444] Developer console is not set up correctly.`
  static CloudProblem problemOf(GoogleSignInException e) {
    final numbers = {
      for (final match in RegExp(
        r'\b(\d+)[:\]]',
      ).allMatches(e.description ?? ''))
        match[1],
    };
    // An app Google does not know.
    if (numbers.contains('28444') || numbers.contains('10')) {
      return CloudProblem.notSetUp;
    }
    // A closed window.
    if (e.code == GoogleSignInExceptionCode.canceled ||
        numbers.contains('16') ||
        numbers.contains('12501')) {
      return CloudProblem.cancelled;
    }
    // No network, and a network too slow.
    return numbers.contains('7') || numbers.contains('15')
        ? CloudProblem.offline
        : CloudProblem.failed;
  }
}
