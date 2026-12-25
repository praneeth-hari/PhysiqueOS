// PhysiqueOS (GPL-3.0). Part of the PhysiqueOS fork of OpenNutriTracker.

/// Why the backup in Google Drive did not work, as far as the user can do
/// something about it.
enum CloudProblem {
  /// The user closed Google's window. Not an error.
  cancelled,
  offline,

  /// Google does not know this app, or its Drive access is off: see
  /// `docs/physiqueos/CLOUD_BACKUP.md`.
  notSetUp,

  /// Google wants the user to agree again.
  signInAgain,
  driveFull,

  /// The file is not a backup this version can read.
  unreadable,

  /// The app shows sample data, which is not worth a backup.
  sampleData,
  failed,
}

/// Never carries an address, a token or anything the user logged, so it can be
/// written to the log.
class CloudFailure implements Exception {
  final CloudProblem problem;
  final String detail;

  const CloudFailure(this.problem, [this.detail = '']);

  @override
  String toString() => 'CloudFailure(${problem.name}) $detail';
}
