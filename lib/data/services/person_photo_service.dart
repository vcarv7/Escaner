import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../core/constants/api_constants.dart';
import 'api_client.dart';

/// Descarga y cachea en memoria las fotos de personas del backend.
///
/// Las fotos viven en el host interno: hay que traerlas por Dio para que
/// apliquen la CA corporativa y el override de IP (un `Image.network` no
/// resuelve el DNS interno). Si la descarga falla, el avatar cae a iniciales.
class PersonPhotoService {
  /// Reemplazable en tests para no tocar red ni canales de plataforma.
  static PersonPhotoService instance = PersonPhotoService();

  /// Con 3 tarjetas visibles el caché casi nunca se llena; el tope es una red
  /// de seguridad contra listas largas reconstruidas en bucle.
  static const int _maxCacheEntries = 64;

  final Future<Uint8List?> Function(String url) _fetch;
  final Map<String, Uint8List> _cache = {};

  PersonPhotoService({Future<Uint8List?> Function(String url)? fetch})
      : _fetch = fetch ?? _fetchFromApi;

  Future<Uint8List?> load(String fotoUrl) async {
    final url = normalizarUrl(fotoUrl);
    if (url == null) return null;

    final cached = _cache[url];
    if (cached != null) return cached;

    final bytes = await _fetch(url);
    if (bytes == null || bytes.isEmpty) return null;

    if (_cache.length >= _maxCacheEntries) {
      _cache.remove(_cache.keys.first);
    }
    _cache[url] = bytes;
    return bytes;
  }

  /// Absoluta se deja tal cual; relativa se resuelve contra [ApiConstants.baseUrl].
  @visibleForTesting
  static String? normalizarUrl(String? fotoUrl) {
    if (fotoUrl == null || fotoUrl.trim().isEmpty) return null;
    final url = fotoUrl.trim();
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    final base = ApiConstants.baseUrl;
    return url.startsWith('/') ? '$base${url.substring(1)}' : '$base$url';
  }

  static Future<Uint8List?> _fetchFromApi(String url) async {
    try {
      final response = await ApiClient().dio.get<List<int>>(
        url,
        options: Options(responseType: ResponseType.bytes),
      );
      final data = response.data;
      return data == null ? null : Uint8List.fromList(data);
    } catch (_) {
      return null;
    }
  }
}
