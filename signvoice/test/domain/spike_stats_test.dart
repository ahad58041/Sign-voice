import 'package:flutter_test/flutter_test.dart';
import 'package:signvoice/features/capture/domain/spike_stats.dart';

void main() {
  void addFrames(SpikeStats stats, int second, int count) {
    for (var i = 0; i < count; i++) {
      stats.add(
        tMs: second * 1000 + i * (1000 ~/ count),
        nativeMs: 20,
        roundTripMs: 30,
        dropped: 1,
        handCount: i.isEven ? 2 : 1,
        hasPose: i.isEven,
      );
    }
  }

  test('is empty before any frame', () {
    final stats = SpikeStats();
    expect(stats.frames, 0);
    expect(stats.medianFps, isNull);
    expect(stats.p10Fps, isNull);
    expect(stats.lastFps, isNull);
  });

  test('leaves out the first and the current second', () {
    final stats = SpikeStats();
    addFrames(stats, 0, 3); // partial first second
    for (var s = 1; s <= 10; s++) {
      addFrames(stats, s, 10 + s); // 11 .. 20 fps
    }
    addFrames(stats, 11, 2); // current, unfinished second
    expect(stats.seconds, 10);
    expect(stats.medianFps, 15);
    expect(stats.p10Fps, 11);
    expect(stats.lastFps, 20);
  });

  test('counts a second with no frames as 0 fps', () {
    final stats = SpikeStats();
    addFrames(stats, 0, 5);
    addFrames(stats, 1, 15);
    addFrames(stats, 3, 15);
    addFrames(stats, 4, 1);
    expect(stats.seconds, 3);
    expect(stats.p10Fps, 0);
  });

  test('sums hands, pose frames and drops', () {
    final stats = SpikeStats();
    addFrames(stats, 0, 4);
    expect(stats.handCounts, [0, 2, 2]);
    expect(stats.poseFrames, 2);
    expect(stats.dropped, 4);
    expect(stats.medianNativeMs, 20);
    expect(stats.toJson()['frames_two_hands'], 2);
  });
}
