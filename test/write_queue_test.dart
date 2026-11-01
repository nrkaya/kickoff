import 'package:kickoff/services/write_queue.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('işler sıraya girdiği sırayla çalışır, hata sırayı durdurmaz', () async {
    final queue = WriteQueue();
    final log = <String>[];

    Future<void> slow(String name) async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      log.add(name);
    }

    final first = queue.run(() => slow('1'));
    final failing = queue.run<void>(() async => throw StateError('bozuk'));
    final last = queue.run(() async {
      log.add('3');
      return 42;
    });

    await first;
    await expectLater(failing, throwsStateError);
    expect(await last, 42);
    expect(log, ['1', '3']);
  });
}
