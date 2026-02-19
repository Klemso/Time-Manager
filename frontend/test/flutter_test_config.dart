import 'dart:async';
import 'package:flutter_test/flutter_test.dart';

/// Minimal test bootstrap for CI.
///
/// Previously we used `golden_toolkit` to preload fonts which caused
/// CI failures because the package is discontinued and incompatible with
/// newer SDKs. Keep the bootstrap minimal: ensure the test binding is
/// initialized and run the tests.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await testMain();
}
