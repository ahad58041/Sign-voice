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

  // Plus Jakarta Sans is bundled, so its OFL licence must ship with the app
  // and appear on the licence page.
  LicenseRegistry.addLicense(() async* {
    final licence = await rootBundle.loadString('assets/fonts/OFL.txt');
    yield LicenseEntryWithLineBreaks(const ['Plus Jakarta Sans'], licence);
  });
  // The library's sign drawings are traced from ISLR landmarks (plan 12.0).
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(['Sign drawings'], _signDataCredit);
  });

  // Settings load here (a few milliseconds, covered by the splash). The
  // database, camera and model open later, on first use (plan 14.1).
  final services = await AppServices.create();
  runApp(SignVoiceApp(services: services));
}

const String _signDataCredit =
    'The moving sign drawings in the library are traced from hand and body '
    'landmarks in the Google Isolated Sign Language Recognition dataset '
    '(Kaggle asl-signs, 2023), recorded by Deaf signers for PopSign. The '
    'underlying videos are licensed under Creative Commons Attribution 4.0 '
    '(CC BY 4.0), https://creativecommons.org/licenses/by/4.0/. The drawings '
    'were changed from the original: one clip per sign, positions measured '
    'from the shoulders, short gaps filled in.';
