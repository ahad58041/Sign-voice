import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:signvoice/features/library/domain/sign_catalogue.dart';
import 'package:signvoice/features/recognition/domain/landmark_contract.dart';
import 'package:signvoice/features/recognition/domain/model_info.dart';

/// Plan 13.6: the shipped model files agree with each other and with the
/// sign catalogue, so a retrained model can never ship with a wrong label.
void main() {
  final info = ModelInfo.parse(
    jsonDecode(File('assets/models/model_info.json').readAsStringSync()),
  );

  test('model_info.json passes every load-time check', () {
    expect(info.featureSize, LandmarkContract.featureSize);
    expect(info.labels.first, 'none');
  });

  test('labels.txt matches model_info.json', () {
    info.checkLabelsFile(File('assets/models/labels.txt').readAsStringSync());
  });

  test('model labels are the catalogue ids, in order', () {
    expect(info.labels.skip(1), SignCatalogue.all.map((s) => s.id));
  });

  test('model file is present and small', () {
    final size = File('assets/models/signs.tflite').lengthSync();
    expect(size, inInclusiveRange(10 * 1024, 2 * 1024 * 1024));
  });
}
