import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../config/network_config.dart';

/// Pure in-process + temp-disk cache for server-managed Splash/Hero/Ad images.
///
/// Uses only `dart:io` + existing `dio` dependency (zero extra pub packages).
/// Falls back cleanly to network or widget fallback on errors, offline, or non-IO platforms.
class AppMediaCache {
  AppMediaCache._();

  static const int _maxCachedFiles = 30;
  static const int _maxFileBytes = 8 * 1024 * 1024;
  static final Map<String, File> _memoryIndex = {};
  static final Set<String> _inFlight = {};

  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 18),
      responseType: ResponseType.bytes,
      followRedirects: true,
      maxRedirects: 2,
    ),
  );

  static String _cacheKey(String url) {
    // Deterministic dual 32-bit FNV-1a hex hash — always positive and safe across 32/64-bit targets.
    var h1 = 0x811c9dc5;
    var h2 = 0x050c5d1f;
    for (final code in url.codeUnits) {
      h1 ^= code;
      h1 = (h1 * 0x01000193) & 0xFFFFFFFF;
      h2 ^= (code + 0x9e3779b9) & 0xFF;
      h2 = (h2 * 0x01000193) & 0xFFFFFFFF;
    }
    final cleanUri = Uri.tryParse(url);
    final path = cleanUri?.path.toLowerCase() ?? '';
    final ext = path.endsWith('.png')
        ? 'png'
        : path.endsWith('.webp')
        ? 'webp'
        : 'jpg';
    final part1 = h1.toUnsigned(32).toRadixString(16).padLeft(8, '0');
    final part2 = h2.toUnsigned(32).toRadixString(16).padLeft(8, '0');
    return '$part1$part2.$ext';
  }

  static Future<Directory?> _cacheDir() async {
    if (kIsWeb) return null;
    try {
      final dir = Directory('${Directory.systemTemp.path}/hayya_media_cache');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    } catch (_) {
      return null;
    }
  }

  /// Synchronously returns a previously indexed cached file if it still exists.
  static File? getCachedFileSync(String? rawUrl) {
    if (kIsWeb) return null;
    final resolved = NetworkConfig.resolveMediaUrl(rawUrl);
    if (resolved == null) return null;
    final cached = _memoryIndex[resolved];
    if (cached != null) {
      try {
        if (cached.existsSync() && cached.lengthSync() > 0) return cached;
      } catch (_) {}
      _memoryIndex.remove(resolved);
    }
    return null;
  }

  /// Looks up a cached image file on disk for the given URL.
  static Future<File?> lookup(String? rawUrl) async {
    if (kIsWeb) return null;
    final resolved = NetworkConfig.resolveMediaUrl(rawUrl);
    if (resolved == null || !resolved.toLowerCase().startsWith('https://')) {
      return null;
    }
    final mem = getCachedFileSync(resolved);
    if (mem != null) return mem;
    final dir = await _cacheDir();
    if (dir == null) return null;
    try {
      final file = File('${dir.path}/${_cacheKey(resolved)}');
      if (await file.exists() && await file.length() > 0) {
        _memoryIndex[resolved] = file;
        return file;
      }
    } catch (_) {}
    return null;
  }

  /// Downloads and persists an HTTPS image into the local temp cache safely.
  static Future<File?> prefetch(String? rawUrl) async {
    if (kIsWeb) return null;
    final resolved = NetworkConfig.resolveMediaUrl(rawUrl);
    if (resolved == null || !resolved.toLowerCase().startsWith('https://')) {
      return null;
    }
    final existing = await lookup(resolved);
    if (existing != null) return existing;
    if (!_inFlight.add(resolved)) return null;
    try {
      final dir = await _cacheDir();
      if (dir == null) return null;
      final res = await _dio.get<List<int>>(resolved);
      final bytes = res.data;
      if (bytes == null || bytes.isEmpty || bytes.length > _maxFileBytes) {
        return null;
      }
      final file = File('${dir.path}/${_cacheKey(resolved)}');
      await file.writeAsBytes(bytes, flush: true);
      _memoryIndex[resolved] = file;
      await _pruneOldFiles(dir);
      return file;
    } catch (_) {
      return null;
    } finally {
      _inFlight.remove(resolved);
    }
  }

  /// Prefetches a small batch of high-priority splash/hero URLs without blocking UI.
  static Future<void> prefetchMany(Iterable<String?> rawUrls) async {
    final unique = <String>{};
    for (final raw in rawUrls) {
      final r = NetworkConfig.resolveMediaUrl(raw);
      if (r != null && r.toLowerCase().startsWith('https://')) unique.add(r);
    }
    for (final url in unique.take(12)) {
      await prefetch(url);
    }
  }

  static Future<void> _pruneOldFiles(Directory dir) async {
    try {
      final entries = await dir
          .list()
          .where((e) => e is File)
          .cast<File>()
          .toList();
      if (entries.length <= _maxCachedFiles) return;
      final dated = <MapEntry<File, DateTime>>[];
      for (final f in entries) {
        final stat = await f.stat();
        dated.add(MapEntry(f, stat.modified));
      }
      dated.sort((a, b) => a.value.compareTo(b.value));
      final removeCount = dated.length - _maxCachedFiles;
      for (var i = 0; i < removeCount; i++) {
        try {
          await dated[i].key.delete();
        } catch (_) {}
      }
    } catch (_) {}
  }

  static Color parseHexColor(String? raw, Color fallback) {
    final cleaned = (raw ?? '').trim().replaceFirst('#', '');
    if (cleaned.length == 3) {
      final expanded = cleaned.split('').map((c) => '$c$c').join();
      final val = int.tryParse('FF$expanded', radix: 16);
      return val != null ? Color(val) : fallback;
    }
    if (cleaned.length == 6) {
      final val = int.tryParse('FF$cleaned', radix: 16);
      return val != null ? Color(val) : fallback;
    }
    if (cleaned.length == 8) {
      final val = int.tryParse(cleaned, radix: 16);
      return val != null ? Color(val) : fallback;
    }
    return fallback;
  }

  static BoxFit parseBoxFit(String? mode) {
    switch ((mode ?? '').trim().toLowerCase()) {
      case 'contain':
        return BoxFit.contain;
      case 'fill':
        return BoxFit.fill;
      case 'cover':
      case 'full_screen':
      default:
        return BoxFit.cover;
    }
  }

  static Alignment parseFocalAlignment(String? focal) {
    switch ((focal ?? '').trim().toLowerCase()) {
      case 'top':
        return Alignment.topCenter;
      case 'bottom':
        return Alignment.bottomCenter;
      case 'left':
        return Alignment.centerLeft;
      case 'right':
        return Alignment.centerRight;
      case 'top_center':
        return const Alignment(0, -0.55);
      case 'bottom_center':
        return const Alignment(0, 0.55);
      case 'center':
      default:
        return Alignment.center;
    }
  }
}

/// Renders a server-managed image from local disk cache first, then HTTPS network,
/// falling back gracefully without flicker or blank boxes.
class CachedMediaImage extends StatefulWidget {
  const CachedMediaImage({
    super.key,
    required this.rawUrl,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.fallback,
  });

  final String? rawUrl;
  final BoxFit fit;
  final Alignment alignment;
  final Widget? fallback;

  @override
  State<CachedMediaImage> createState() => _CachedMediaImageState();
}

class _CachedMediaImageState extends State<CachedMediaImage> {
  File? _file;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(covariant CachedMediaImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.rawUrl != widget.rawUrl) {
      _file = null;
      _resolve();
    }
  }

  void _resolve() {
    final syncFile = AppMediaCache.getCachedFileSync(widget.rawUrl);
    if (syncFile != null) {
      _file = syncFile;
      return;
    }
    final url = NetworkConfig.resolveMediaUrl(widget.rawUrl);
    if (url == null) return;
    AppMediaCache.lookup(url).then((found) {
      if (!mounted) return;
      if (found != null) {
        setState(() => _file = found);
      } else {
        AppMediaCache.prefetch(url).then((downloaded) {
          if (mounted && downloaded != null && _file == null) {
            setState(() => _file = downloaded);
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final fallbackWidget = widget.fallback ?? const SizedBox.shrink();
    final local = _file;
    if (local != null) {
      return Image.file(
        local,
        fit: widget.fit,
        alignment: widget.alignment,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => _networkOrFallback(fallbackWidget),
      );
    }
    return _networkOrFallback(fallbackWidget);
  }

  Widget _networkOrFallback(Widget fallbackWidget) {
    final resolved = NetworkConfig.resolveMediaUrl(widget.rawUrl);
    if (resolved == null || !resolved.toLowerCase().startsWith('https://')) {
      return fallbackWidget;
    }
    return Image.network(
      resolved,
      fit: widget.fit,
      alignment: widget.alignment,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => fallbackWidget,
    );
  }
}
