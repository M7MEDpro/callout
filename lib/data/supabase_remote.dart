import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'changes.dart';
import 'models.dart';
import 'remote.dart';

/// Talks to the schema in `supabase/migrations`. One call reads the day, one
/// call takes a change, and photos go to a private bucket.
class SupabaseRemote implements Remote {
  SupabaseRemote(this._db);

  final SupabaseClient _db;
  static const _bucket = 'job-photos';

  Future<T> _reach<T>(Future<T> Function() f) async {
    try {
      if (_db.auth.currentUser == null) await _db.auth.signInAnonymously();
      return await f();
    } on PostgrestException catch (e) {
      final why = _sentences.entries
          .where((s) => e.message.contains(s.key))
          .firstOrNull
          ?.value;
      if (why != null) throw Refused(why);
      // The database read it and it's wrong: trying again would block the queue
      // for ever. Anything else is the server having a bad moment.
      if (RegExp('^(22|23|42|P0)').hasMatch(e.code ?? '')) {
        throw Refused(_sentences['bad_change']!);
      }
      throw const NoSignal();
    } on Refused {
      rethrow;
    } on Object {
      // Timeouts, lost sockets, a server that's restarting: all worth another try.
      throw const NoSignal();
    }
  }

  static const _sentences = {
    'not_yours': 'That job was given to someone else.',
    'already_over': 'That job was already closed.',
    'not_in_van': 'The office shows fewer of that part in your van.',
    'bad_change': 'The office couldn’t read one of your changes.',
  };

  @override
  Future<Day> day() => _reach(() async {
    final now = DateTime.now();
    final from = DateTime(now.year, now.month, now.day);
    final j = Map<String, dynamic>.from(
      await _db.rpc<Map<String, dynamic>>(
        'my_day',
        params: {
          'p_from': from.toUtc().toIso8601String(),
          'p_to': DateTime(
            now.year,
            now.month,
            now.day + 1,
          ).toUtc().toIso8601String(),
        },
      ),
    )..['date'] = from.toIso8601String();
    for (final job in j['jobs'] as List) {
      for (final s in job['shots'] as List) {
        s['path'] = await _db.storage
            .from(_bucket)
            .createSignedUrl(s['path'] as String, 60 * 60 * 12);
      }
    }
    return Day.of(j);
  });

  @override
  Future<void> send(Change c) => _reach(() async {
    var data = c.data;
    if (c.kind == Kind.shot) {
      final file = File(data['path'] as String);
      if (!file.existsSync()) {
        throw const Refused('A photo was no longer on this phone.');
      }
      final to = '${_db.auth.currentUser!.id}/${data['shot']}.jpg';
      await _db.storage
          .from(_bucket)
          .upload(
            to,
            file,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: true,
            ),
          );
      data = {...data, 'path': to};
    }
    await _db.rpc<void>(
      'apply_change',
      params: {
        'p_id': c.id,
        'p_job': c.job.isEmpty ? null : c.job,
        'p_kind': c.kind.name,
        'p_data': data,
        'p_at': c.at.toUtc().toIso8601String(),
      },
    );
  });
}
