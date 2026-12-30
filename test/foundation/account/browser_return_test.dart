import 'dart:convert';
import 'dart:ui' show Color, FontWeight;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:namaa/foundation/account/browser_return.dart';

const _colors = (
  background: Color(0xFFFFFFFF),
  title: Color(0xFF111111),
  text: Color(0xFF5A5A5A),
);

const _page = ReturnPage(
  title: 'ارجع <لنماء>',
  text: 'You can "close" & go.',
  language: 'ar',
  rightToLeft: true,
  light: _colors,
  dark: (
    background: Color(0xFF000000),
    title: Color(0xFFF2F2F2),
    text: Color(0xFFA8A8A8),
  ),
  titleFont: (size: 31, height: 1.5, weight: FontWeight.w500),
  textFont: (size: 17, height: 1.75, weight: FontWeight.w300),
);

void main() {
  late BrowserReturn back;
  setUp(() async => back = await BrowserReturn.listen(_page));
  tearDown(() => back.close());

  Future<http.Response> ask(String query, {String path = '/'}) =>
      http.get(back.address.replace(path: path, query: query));

  test('the code comes back, and the browser is told what to do', () async {
    expect(back.address.host, '127.0.0.1');
    expect(back.address.path, '/');
    final answer = await ask('code=abc');
    expect(await back.code, 'abc');
    expect(answer.statusCode, 200);
    expect(answer.headers['cache-control'], 'no-store');
    expect(answer.headers['referrer-policy'], 'no-referrer');
    expect(answer.headers['content-type'], contains('charset=utf-8'));
    final page = utf8.decode(answer.bodyBytes);
    expect(page, contains('<html lang="ar" dir="rtl">'));
    expect(page, contains('ارجع &lt;لنماء&gt;'));
    expect(page, contains('&quot;close&quot; &amp; go.'));
    expect(page, isNot(contains('<لنماء>')));
    expect(page, contains('prefers-color-scheme:dark'));
    expect(page, contains('background:#000000'));
    expect(
      page,
      contains('h1{font-size:31.0px;line-height:1.5;font-weight:500;'),
    );
    expect(
      page,
      contains('p{font-size:17.0px;line-height:1.75;font-weight:300;'),
    );
  });

  test('a refusal is no code', () async {
    await ask('error=access_denied&error_description=no');
    expect(await back.code, isNull);
  });

  test('another error is thrown', () async {
    await ask('error=server_error');
    await expectLater(back.code, throwsA(isA<BrowserReturnError>()));
  });

  test('other things that a browser asks for are not the answer', () async {
    expect((await ask('', path: '/favicon.ico')).statusCode, 404);
    expect((await ask('code=no', path: '/other')).statusCode, 404);
    expect((await ask('')).statusCode, 404);
    expect((await http.post(back.address)).statusCode, 404);
    await ask('code=abc');
    expect(await back.code, 'abc');
  });

  test('closing ends the wait and the address, at any time', () async {
    await back.close();
    await back.close();
    expect(await back.code, isNull);
    await expectLater(http.get(back.address), throwsA(isA<Exception>()));
  });
}
