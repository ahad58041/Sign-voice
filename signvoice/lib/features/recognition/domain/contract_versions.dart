/// Version numbers of the written contracts in plan section 4. Change the
/// plan text first, then bump the number here and in the Kotlin and Python
/// code together.
abstract final class ContractVersions {
  /// Coordinates, handedness and frame rate rules (plan 4.1, 4.2).
  static const int contract = 1;

  /// Clip file format (plan 4.3).
  static const int clipSchema = 1;
}
