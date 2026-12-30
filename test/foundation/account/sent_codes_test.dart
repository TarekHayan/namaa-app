import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/foundation/account/sent_codes.dart';

void main() {
  late DateTime now;
  late SentCodes codes;

  setUp(() {
    now = DateTime(2030);
    codes = SentCodes(now: () => now);
  });

  Duration wait([CodeKind kind = CodeKind.confirm, String email = 'a@b.c']) =>
      codes.untilNext(kind, email);

  test('the next code waits for a minute', () {
    expect(wait(), Duration.zero);
    codes.sent(CodeKind.confirm, ' A@B.c ');
    expect(wait(), SentCodes.wait);
    now = now.add(const Duration(seconds: 45));
    expect(wait(), const Duration(seconds: 15));
    now = now.add(const Duration(seconds: 45));
    expect(wait(), Duration.zero);
  });

  test('every kind and email waits for itself', () {
    codes.sent(CodeKind.confirm, 'a@b.c');
    expect(wait(CodeKind.recover), Duration.zero);
    expect(wait(CodeKind.confirm, 'other@b.c'), Duration.zero);
  });

  test('a code is old only when we know when it was sent', () {
    bool isOld() => codes.isOld(CodeKind.confirm, 'a@b.c');
    expect(isOld(), isFalse);
    codes.sent(CodeKind.confirm, 'a@b.c');
    now = now.add(SentCodes.lasts);
    expect(isOld(), isFalse);
    now = now.add(const Duration(seconds: 1));
    expect(isOld(), isTrue);
  });
}
