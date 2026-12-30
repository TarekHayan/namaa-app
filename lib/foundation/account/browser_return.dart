import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Color, FontWeight;

/// The colors of one theme of the page.
typedef ReturnColors = ({Color background, Color title, Color text});

/// How one kind of words on the page is set. [height] counts in sizes.
typedef ReturnFont = ({double size, double height, FontWeight weight});

/// What the browser shows once it is back. The app gives it, since its words,
/// colors and sizes are not known here.
class ReturnPage {
  const ReturnPage({
    required this.title,
    required this.text,
    required this.language,
    required this.rightToLeft,
    required this.light,
    required this.dark,
    required this.titleFont,
    required this.textFont,
  });

  final String title;
  final String text;
  final String language;
  final bool rightToLeft;
  final ReturnColors light;
  final ReturnColors dark;
  final ReturnFont titleFont;
  final ReturnFont textFont;

  String get html {
    const escape = HtmlEscape();
    String hex(Color color) =>
        '#${(color.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
    String colors(ReturnColors of) =>
        'body{background:${hex(of.background)};color:${hex(of.text)}}'
        'h1{color:${hex(of.title)}}';
    String font(ReturnFont of) =>
        'font-size:${of.size}px;line-height:${of.height};'
        'font-weight:${of.weight.value}';
    return '<!DOCTYPE html>'
        '<html lang="${escape.convert(language)}" '
        'dir="${rightToLeft ? 'rtl' : 'ltr'}">'
        '<head><meta charset="utf-8">'
        '<meta name="viewport" content="width=device-width,initial-scale=1">'
        '<title>${escape.convert(title)}</title>'
        '<style>'
        'body{margin:0;min-height:100vh;display:flex;flex-direction:column;'
        'justify-content:center;align-items:center;text-align:center;'
        'padding:0 24px;box-sizing:border-box;'
        'font-family:system-ui,sans-serif}'
        'h1{${font(titleFont)};margin:0 0 8px}'
        'p{${font(textFont)};margin:0}'
        '${colors(light)}'
        '@media (prefers-color-scheme:dark){${colors(dark)}}'
        '</style></head>'
        '<body><h1>${escape.convert(title)}</h1>'
        '<p>${escape.convert(text)}</p></body></html>';
  }
}

/// The browser came back with an error that is not a refusal.
class BrowserReturnError implements Exception {
  const BrowserReturnError(this.error);

  final String error;

  @override
  String toString() => 'BrowserReturnError($error)';
}

/// An address on this computer that the browser comes back to after signing
/// in, open until [close].
class BrowserReturn {
  BrowserReturn._(this._server, this._page)
    : address = Uri.parse('http://127.0.0.1:${_server.port}/') {
    // An error may come while nobody waits any more.
    _code.future.ignore();
    _server.listen((request) => unawaited(_answer(request)));
  }

  static Future<BrowserReturn> listen(ReturnPage page) async => BrowserReturn._(
    await HttpServer.bind(InternetAddress.loopbackIPv4, 0),
    page,
  );

  final HttpServer _server;
  final ReturnPage _page;
  final _code = Completer<String?>();
  bool _answered = false;
  Future<void>? _closing;

  final Uri address;

  /// The code that came back, or null when the person refused, or it was
  /// closed before anything came.
  Future<String?> get code => _code.future;

  Future<void> _answer(HttpRequest request) async {
    final asked = request.uri.queryParameters;
    final code = asked['code'];
    final error = asked['error'];
    final response = request.response..persistentConnection = false;
    try {
      // A browser asks for other things too, such as an icon.
      if (_answered ||
          request.method != 'GET' ||
          request.uri.path != '/' ||
          code == null && error == null) {
        response.statusCode = HttpStatus.notFound;
        await response.close();
        return;
      }
      _answered = true;
      response.headers
        ..contentType = ContentType.html
        ..set(HttpHeaders.cacheControlHeader, 'no-store')
        ..set('Referrer-Policy', 'no-referrer');
      response.add(utf8.encode(_page.html));
      // Sent in full before anyone is told, since they close the server.
      await response.close();
    } on Exception {
      // The browser left, and what it brought still counts.
      if (!_answered) return;
    }
    if (_code.isCompleted) return;
    if (error == null) {
      _code.complete(code);
    } else if (error == 'access_denied') {
      _code.complete(null);
    } else {
      _code.completeError(BrowserReturnError(error));
    }
  }

  /// Safe at any time, and more than once.
  Future<void> close() => _closing ??= () async {
    // An answer that is on its way says it by itself.
    if (!_answered && !_code.isCompleted) _code.complete(null);
    await _server.close();
  }();
}
