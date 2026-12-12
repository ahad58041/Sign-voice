import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

/// Runs every test with the system's "remove animations" setting on, as a
/// phone with reduced motion would. Endless decorative animations (the Home
/// hand) then stand still, so `pumpAndSettle` can settle. Tests about motion
/// set their own MediaQuery.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
  });
  tearDown(binding.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await testMain();
}
