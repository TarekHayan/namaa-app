import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart';
import 'package:injectable/injectable.dart';

/// Asks the public list of leaked passwords about a password, without telling
/// it the password: only the first five characters of its hash leave the
/// device, and the rest is compared here.
@lazySingleton
class LeakedPasswords {
  LeakedPasswords({
    @ignoreParam Client? line,
    @ignoreParam this._limit = const Duration(seconds: 3),
  }) : _line = line ?? Client();

  final Client _line;
  final Duration _limit;

  /// False also when the list cannot be asked: it must not keep anybody from
  /// an account.
  Future<bool> has(String password) async {
    final hash = '${sha1.convert(utf8.encode(password))}'.toUpperCase();
    final rest = hash.substring(5);
    try {
      final answer = await _line
          .get(
            Uri.https(
              'api.pwnedpasswords.com',
              '/range/${hash.substring(0, 5)}',
            ),
            // So that the size of the answer does not tell what was asked.
            headers: {'Add-Padding': 'true'},
          )
          .timeout(_limit);
      if (answer.statusCode != 200) return false;
      return const LineSplitter().convert(answer.body).any((row) {
        final [found, ...count] = row.split(':');
        // A row that was seen no times is padding.
        return found == rest && int.parse(count.single) > 0;
      });
    } on Object {
      return false;
    }
  }
}
