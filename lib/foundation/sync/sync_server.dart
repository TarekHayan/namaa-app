import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

typedef Json = Map<String, dynamic>;

/// What the synchronization asks of the server. The answers come from
/// `supabase/migrations`, where the changes are merged.
///
/// Every question says that it comes from [accountId], and the server refuses
/// it when somebody else is signed in meanwhile.
class SyncServer {
  SyncServer(this._client, this.accountId);

  final SupabaseClient _client;
  final String accountId;

  /// Hands over what was changed here, when this device takes the time to be
  /// [clock]. Sending it twice does no harm.
  Future<PushAnswer> push({
    required int clock,
    required List<String> newScopes,
    required List<Json> changes,
  }) async => PushAnswer(
    await _client.rpc<Json>(
      'sync_push',
      params: {
        'account': accountId,
        'clock': clock,
        'new_scopes': newScopes,
        'changes': changes,
      },
    ),
  );

  /// Asks for what came after [cursors].
  Future<PullAnswer> pull(Map<String, int> cursors) async => PullAnswer(
    await _client.rpc<Json>(
      'sync_pull',
      params: {'account': accountId, 'cursors': cursors},
    ),
  );

  /// What the server says by itself to the open devices of the account.
  Stream<ServerNews> news() {
    late final RealtimeChannel channel;
    late final StreamController<ServerNews> news;
    news = StreamController(
      onListen: () => channel = _client
          .channel(
            'account:$accountId',
            opts: const RealtimeChannelConfig(private: true),
          )
          .onBroadcast(
            event: 'changed',
            callback: (message) => news.add(ScopeChanged._(message['payload'])),
          )
          .onBroadcast(
            event: 'session_ended',
            callback: (_) => news.add(const SessionEnded()),
          )
          .subscribe((status, _) {
            if (news.isClosed) return;
            news.add(
              status == RealtimeSubscribeStatus.subscribed
                  ? const Connected()
                  : const Disconnected(),
            );
          }),
      onCancel: () => _client.removeChannel(channel),
    );
    return news.stream;
  }
}

sealed class ServerNews {
  const ServerNews();
}

/// From now on the server says what changes.
final class Connected extends ServerNews {
  const Connected();
}

/// Changes go unheard until the next [Connected].
final class Disconnected extends ServerNews {
  const Disconnected();
}

/// A session of the account has ended, perhaps the one of this device.
final class SessionEnded extends ServerNews {
  const SessionEnded();
}

final class ScopeChanged extends ServerNews {
  const ScopeChanged(this.scope, this.version);

  ScopeChanged._(Json message)
    : this(message['scope'] as String, message['version'] as int?);

  final String scope;

  /// Null when the account became a Member of [scope], or is not one any more.
  final int? version;
}

extension type PushAnswer(Json _json) {
  /// The time on the server, in milliseconds.
  int get now => _json['now'] as int;

  /// The records that were sent, as they stand after merging.
  List<ServerRecord> get records => (_json['records'] as List).cast();

  List<RefusedChange> get refused => (_json['refused'] as List).cast();

  /// The version of each scope before and after this push.
  Map<String, (int, int)> get versions => {
    for (final MapEntry(key: scope, value: versions)
        in (_json['versions'] as Json).entries)
      scope: (versions[0] as int, versions[1] as int),
  };
}

extension type PullAnswer(Json _json) {
  int get now => _json['now'] as int;

  /// How far each scope of the account was read.
  Map<String, int> get cursors => (_json['cursors'] as Json).cast();

  bool get more => _json['more'] as bool;
  List<ServerRecord> get records => (_json['records'] as List).cast();
}

extension type ServerRecord(Json _json) {
  String get scope => _json['scope'] as String;
  String get kind => _json['kind'] as String;
  String get id => _json['id'] as String;
  String get author => _json['by'] as String;
  Json get data => _json['data'] as Json;
}

extension type RefusedChange(Json _json) {
  String get kind => _json['kind'] as String;
  String get id => _json['id'] as String;
  String get reason => _json['reason'] as String;

  /// The server has no such record: it wants all of it.
  static const unknown = 'unknown_record';
}
