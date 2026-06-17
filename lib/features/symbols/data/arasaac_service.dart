import 'package:dio/dio.dart';

import '../../../core/utils/logger.dart';

/// ARASAAC Pictogram API — free, open, no auth required.
/// https://api.arasaac.org
class ArasaacSymbol {
  final int id;
  final String label;
  final String imageUrl;

  const ArasaacSymbol({
    required this.id,
    required this.label,
    required this.imageUrl,
  });
}

class ArasaacService {
  ArasaacService._();
  static final ArasaacService instance = ArasaacService._();

  static const _baseUrl = 'https://api.arasaac.org/api';
  static const _imageBase = 'https://static.arasaac.org/pictograms';

  late final Dio _dio = Dio(
    BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Accept': 'application/json'},
    ),
  );

  /// Search for pictograms matching [query] in [language] (default: en).
  Future<List<ArasaacSymbol>> search(
    String query, {
    String language = 'en',
    int limit = 40,
  }) async {
    if (query.trim().isEmpty) return [];
    try {
      final response = await _dio.get<List<dynamic>>(
        '/pictograms/$language/search/${Uri.encodeComponent(query.trim())}',
      );
      final data = response.data ?? [];
      return data
          .take(limit)
          .map((item) {
            final map = item as Map<String, dynamic>;
            final id = map['_id'] as int;
            final keywords = map['keywords'] as List<dynamic>? ?? [];
            final label = keywords.isNotEmpty
                ? (keywords.first as Map<String, dynamic>)['keyword']
                        as String? ??
                    query
                : query;
            return ArasaacSymbol(
              id: id,
              label: label,
              imageUrl: '$_imageBase/$id/${id}_2500.png',
            );
          })
          .toList();
    } on DioException catch (e) {
      AppLogger.warning('ARASAAC search failed: $e');
      return [];
    }
  }

  /// Fetch the most popular/recent pictograms as a starting gallery.
  Future<List<ArasaacSymbol>> lastUploaded({
    String language = 'en',
    int limit = 40,
  }) async {
    try {
      final response = await _dio.get<List<dynamic>>(
        '/pictograms/lastUploaded',
      );
      final data = response.data ?? [];
      return data
          .take(limit)
          .map((item) {
            final map = item as Map<String, dynamic>;
            final id = map['_id'] as int;
            final keywords = map['keywords'] as List<dynamic>? ?? [];
            final label = keywords.isNotEmpty
                ? (keywords.first as Map<String, dynamic>)['keyword']
                        as String? ??
                    'Symbol'
                : 'Symbol';
            return ArasaacSymbol(
              id: id,
              label: label,
              imageUrl: '$_imageBase/$id/${id}_2500.png',
            );
          })
          .toList();
    } on DioException catch (e) {
      AppLogger.warning('ARASAAC lastUploaded failed: $e');
      return [];
    }
  }

  String imageUrl(int id) => '$_imageBase/$id/${id}_2500.png';
}
