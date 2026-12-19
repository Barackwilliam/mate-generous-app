import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../api/api_client.dart';

/// Keeps audio on the phone so it plays without a network.
///
/// After each sync the newest [autoCount] audio messages the reader may open
/// are downloaded quietly. Any other audio is saved the first time it is
/// played. Files stay until the app is removed.
class AudioStore extends ChangeNotifier {
  AudioStore(this.api, {http.Client? client, Future<Directory> Function()? folder})
      : _http = client ?? http.Client(),
        _folderFn = folder ?? _defaultFolder {
    api.synced.addListener(_onSynced);
  }

  static const autoCount = 10;

  final ApiClient api;
  final http.Client _http;
  final Future<Directory> Function() _folderFn;
  Directory? _dir;
  final _have = <String>{};
  final _busy = <String, Future<bool>>{};
  bool _ready = false;

  /// The newest audio the app wants on the phone (from the last sync).
  List<String> wanted = const [];

  /// True when the last download failed for lack of a network.
  bool offline = false;

  /// Downloads still to do in the current sync.
  int pending = 0;

  static Future<Directory> _defaultFolder() async {
    final base = await getApplicationSupportDirectory();
    return Directory('${base.path}/audio');
  }

  Future<Directory?> _folder() async {
    if (_dir != null) return _dir;
    try {
      final d = await _folderFn();
      if (!await d.exists()) await d.create(recursive: true);
      _dir = d;
      if (!_ready) {
        await for (final f in d.list()) {
          final name = f.uri.pathSegments.last;
          if (name.endsWith('.audio')) _have.add(name.substring(0, name.length - 6));
        }
        _ready = true;
        notifyListeners();
      }
      return d;
    } catch (_) {
      return null; // no storage (e.g. tests): stream only
    }
  }

  /// Reads the folder once so [has] knows what is already saved.
  Future<void> init() async => _folder();

  bool has(String slug) => _have.contains(slug);

  /// Wanted audio that is not on the phone yet.
  int get missing => wanted.where((s) => !_have.contains(s)).length;

  Future<File?> file(String slug) async {
    final d = await _folder();
    if (d == null || !_have.contains(slug)) return null;
    final f = File('${d.path}/$slug.audio');
    return await f.exists() ? f : null;
  }

  void _onSynced() => unawaited(syncLatest());

  /// Downloads the newest audio the reader may open, one at a time.
  Future<void> syncLatest() async {
    if (await _folder() == null) return;
    try {
      final items = await api.contents(audioOnly: true);
      wanted = items.where((c) => !c.isLocked).take(autoCount).map((c) => c.slug).toList();
      offline = false; // the server answered, so the phone is online
    } catch (_) {
      return;
    }
    final todo = wanted.where((s) => !_have.contains(s)).toList();
    pending = todo.length;
    notifyListeners();
    for (final slug in todo) {
      final ok = await download(slug);
      pending--;
      notifyListeners();
      if (!ok && offline) break; // no network: stop, try again on the next sync
    }
    pending = 0;
    notifyListeners();
  }

  /// Saves one message's audio. Returns false when it could not be saved.
  Future<bool> download(String slug) {
    if (_have.contains(slug)) return Future.value(true);
    return _busy[slug] ??= _download(slug).whenComplete(() {
      _busy.remove(slug); // not returned: whenComplete would wait on this same future
    });
  }

  Future<bool> _download(String slug) async {
    final d = await _folder();
    if (d == null) return false;
    final part = File('${d.path}/$slug.part');
    try {
      final url = await api.audioUrl(slug);
      final res = await _http.send(http.Request('GET', Uri.parse(url))).timeout(const Duration(seconds: 70));
      if (res.statusCode != 200) {
        await res.stream.drain<void>();
        return false;
      }
      final sink = part.openWrite();
      try {
        await sink.addStream(res.stream);
      } finally {
        await sink.close();
      }
      await part.rename('${d.path}/$slug.audio');
      _have.add(slug);
      offline = false;
      notifyListeners();
      return true;
    } catch (e) {
      if (e is SocketException || e is http.ClientException || e is TimeoutException ||
          (e is ApiException && e.message == 'offline')) {
        if (!offline) {
          offline = true;
          notifyListeners();
        }
      }
      try {
        if (await part.exists()) await part.delete();
      } catch (_) {}
      return false;
    }
  }

  @override
  void dispose() {
    api.synced.removeListener(_onSynced);
    super.dispose();
  }
}
