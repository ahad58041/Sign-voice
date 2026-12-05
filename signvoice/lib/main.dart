import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:signvoice/app.dart';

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

  runApp(const SignVoiceApp());
}
