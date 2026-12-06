import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:signvoice/app.dart';
import 'package:signvoice/core/app_scope.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // The recogniser is trained on upright video (plan 4.1), so the app is
  // portrait only. The manifest sets the same lock for the first frame.
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // The Figtree font is bundled, so its OFL licence must ship with the app
  // and appear on the licence page.
  LicenseRegistry.addLicense(() async* {
    final licence = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Figtree'], licence);
  });

  // Settings load here (a few milliseconds, covered by the splash). The
  // database, camera and model open later, on first use (plan 14.1).
  final services = await AppServices.create();
  runApp(SignVoiceApp(services: services));
}
