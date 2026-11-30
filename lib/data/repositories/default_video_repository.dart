import '../../core/constants/app_constants.dart';
import '../../core/errors/result.dart';
import '../../services/video/video_resolver.dart';
import '../models/video_info.dart';
import 'video_repository.dart';

/// Resolver wrapper with a small TTL cache (stream URLs expire, so the TTL is short).
final class DefaultVideoRepository implements VideoRepository {
  DefaultVideoRepository(this._resolver, {DateTime Function()? clock})
      : _now = clock ?? DateTime.now;

  final VideoResolver _resolver;
  final DateTime Function() _now;
  final Map<String, _Entry> _cache = {};

  @override
  Future<Result<VideoInfo>> analyze(String input, {bool forceRefresh = false}) async {
    final key = input.trim();
    if (!forceRefresh) {
      final hit = _cache.remove(key);
      if (hit != null && _now().isBefore(hit.expiresAt)) {
        _cache[key] = hit; // refresh LRU position
        return Ok(hit.info);
      }
    }
    final result = await _resolver.resolve(key);
    if (result case Ok(:final value)) {
      _cache[key] = _Entry(value, _now().add(AppConstants.resolveCacheTtl));
      while (_cache.length > AppConstants.resolveCacheCapacity) {
        _cache.remove(_cache.keys.first);
      }
    }
    return result;
  }
}

final class _Entry {
  const _Entry(this.info, this.expiresAt);
  final VideoInfo info;
  final DateTime expiresAt;
}
