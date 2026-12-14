import 'package:flutter_test/flutter_test.dart';
import 'package:nspanel_app/studio/away_dim.dart';

void main() {
  late DateTime now;
  late int level;
  late List<int> set;
  late AwayDimmer d;

  setUp(() {
    now = DateTime(2026, 12, 14, 12);
    level = 200;
    set = [];
    d = AwayDimmer(
      setLevel: (v) async {
        level = v;
        set.add(v);
        return true;
      },
      readLevel: () async => level,
      now: () => now,
    );
  });

  void rest(double v, [int n = 60]) {
    for (var i = 0; i < n; i++) {
      d.feed(v);
    }
  }

  Future<void> wait(int seconds) async {
    now = now.add(Duration(seconds: seconds));
    d.tick();
    await Future<void>.delayed(Duration.zero);
  }

  test('dims after nobody has been near, and not before', () async {
    rest(55);
    await wait(10);
    expect(d.dimmed, isFalse);
    await wait(25);
    expect(d.dimmed, isTrue);
    expect(level, 20);
  });

  test('walking up brings the screen back to where it was', () async {
    rest(55);
    await wait(40);
    expect(d.dimmed, isTrue);
    // the dim screen has a resting level of its own, learned after settling
    rest(40);
    expect(d.dimmed, isTrue);
    d.feed(80);
    d.feed(80);
    await Future<void>.delayed(Duration.zero);
    expect(d.dimmed, isFalse);
    expect(level, 200);
  });

  test('the backlight change itself is not read as somebody arriving', () async {
    rest(55);
    await wait(40);
    expect(d.dimmed, isTrue);
    // the sensor now sees less of the screen's own light
    rest(30, 200);
    expect(d.dimmed, isTrue);
    expect(set, [20]);
  });

  test('a touch restores at once and somebody standing there keeps it bright', () async {
    rest(55);
    await wait(40);
    d.touch();
    await Future<void>.delayed(Duration.zero);
    expect(d.dimmed, isFalse);
    rest(55, 25);
    // somebody near, the whole time
    for (var i = 0; i < 6; i++) {
      d.feed(90);
      d.feed(90);
      await wait(10);
    }
    expect(d.dimmed, isFalse);
  });

  test('away: 0 turns it off; the screensaver takes the screen back', () async {
    d.configure({'away': 0});
    rest(55);
    await wait(120);
    expect(d.dimmed, isFalse);

    d.configure({'away': 40, 'away_after': 10});
    await wait(15);
    expect(level, 40);
    d.allowed = false;
    await Future<void>.delayed(Duration.zero);
    expect(d.dimmed, isFalse);
    expect(level, 200);
  });
}
