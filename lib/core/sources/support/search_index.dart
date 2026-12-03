import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:anilord/core/sources/failures/anime_failure.dart';
import 'package:anilord/core/sources/support/json_x.dart';

/// The index name and required attributes for one query family.
const List<String> seriesAttributes = <String>[
  'name',
  'english_title',
  'anime_id',
  'objectID',
  'poster',
  'poster_uri',
  'details',
  'tags',
  'cover_uri',
  'rating',
  'doc_ref',
  'year',
];

const List<String> latestAttributes = <String>[
  'show_name',
  'show_id',
  'episode_id',
  'episode_number',
  'image_url',
  'show_image_url',
  'episode_created',
  'english_title',
  'name',
  'anime_id',
  'objectID',
  'poster',
  'cover_uri',
  'duration',
];

/// Reads the catalogue's own credentials from its settings document and
/// queries the search indexes they unlock.
///
/// Credentials are read again after 45 minutes. When a key is rejected the
/// settings document is re-read once and the query retried, because the
/// public key published there is rotated.
class SearchIndexClient {
  SearchIndexClient(this._dio, this._firestore);

  final Dio _dio;
  final FirestoreClient _firestore;

  Map<String, dynamic>? _settings;
  DateTime? _loadedAt;
  static const Duration _settingsTtl = Duration(minutes: 45);

  Future<Map<String, dynamic>> query({
    required String index,
    required Map<String, Object?> params,
  }) async {
    if (index.trim().isEmpty || index.contains(' ')) {
      throw const NotFoundFailure();
    }
    var settings = await _freshSettings();
    var body = await _post(index, settings, params);
    if (body == null) {
      // The published key was rotated: read the settings again and retry.
      _settings = null;
      settings = await _freshSettings();
      body = await _post(index, settings, params);
    }
    if (body == null) throw const NetworkFailure();
    return body;
  }

  Future<Map<String, dynamic>?> _post(
    String index,
    Map<String, dynamic> settings,
    Map<String, Object?> params,
  ) async {
    final appId = settings.str('app_id');
    final key = settings.str('api_key');
    if (appId == null || key == null || key.isEmpty) return null;
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        'https://$appId-dsn.algolia.net/1/indexes/$index/query',
        data: <String, Object?>{'params': _encodeParameters(params)},
        options: Options(
          headers: <String, String>{
            'X-Algolia-Application-Id': appId,
            'X-Algolia-API-Key': key,
          },
          responseType: ResponseType.json,
          validateStatus: (int? status) => status == 200 || status == 403,
        ),
      );
      if (response.statusCode != 200) return null;
      return response.data;
    } on DioException catch (error) {
      if (error.response?.statusCode == 403) return null;
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _freshSettings() async {
    final loadedAt = _loadedAt;
    if (_settings != null &&
        loadedAt != null &&
        DateTime.now().difference(loadedAt) < _settingsTtl) {
      return _settings!;
    }
    final document = await _firestore.get('Settings', 'constants');
    final value =
        document.obj('search_settings') ?? document.obj('search_settings2');
    if (value == null) throw const NetworkFailure();
    _settings = value;
    _loadedAt = DateTime.now();
    return value;
  }

  String _encodeParameters(Map<String, Object?> params) {
    final parts = <String>[];
    for (final entry in params.entries) {
      final value = entry.value;
      if (value == null) continue;
      final encoded = value is List ? jsonEncode(value) : value.toString();
      parts.add('${entry.key}=${Uri.encodeComponent(encoded)}');
    }
    return parts.join('&');
  }
}

/// Reads the catalogue's document store.
class FirestoreClient {
  FirestoreClient(this._dio);

  final Dio _dio;

  static const String _key = 'AIzaSyAcbWRwfFNnCpoydDXlEALWnM_TYVcJOMU';
  static const String _project = 'animewitcher-1c66d';
  static const String _base =
      'https://firestore.googleapis.com/v1/projects/$_project/databases/(default)';

  /// Reads one document, e.g. `Settings/constants`.
  Future<Map<String, dynamic>> get(String collection, String document) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_base/documents/$collection/$document',
      queryParameters: <String, Object?>{'key': _key},
      options: Options(responseType: ResponseType.json),
    );
    return _decodeDocument(response.data) ?? const <String, dynamic>{};
  }

  /// Reads a collection, up to [pageSize] documents.
  Future<List<Map<String, dynamic>>> query(
    String collection, {
    int pageSize = 2000,
  }) async {
    final response = await _dio.post<List<dynamic>>(
      '$_base/documents:runQuery',
      queryParameters: <String, Object?>{'key': _key},
      data: <String, Object?>{
        'structuredQuery': <String, Object?>{
          'from': <Object?>[
            <String, Object?>{'collectionId': collection},
          ],
          'limit': pageSize,
        },
      },
      options: Options(responseType: ResponseType.json),
    );
    final entries = response.data;
    if (entries == null) return const [];
    final documents = <Map<String, dynamic>>[];
    for (final entry in entries) {
      if (entry is! Map) continue;
      final document = entry['document'];
      if (document is! Map) continue;
      final decoded = _decodeDocument(document);
      if (decoded != null) documents.add(decoded);
    }
    return documents;
  }

  Map<String, dynamic>? _decodeDocument(Object? document) {
    if (document is! Map) return null;
    final fields = document['fields'];
    if (fields is! Map) return null;
    return <String, dynamic>{
      for (final entry in fields.entries)
        entry.key.toString(): _decodeValue(entry.value),
    };
  }

  Object? _decodeValue(Object? value) {
    if (value is! Map) return value;
    if (value.containsKey('stringValue')) return value['stringValue'];
    if (value.containsKey('integerValue')) {
      return int.tryParse(value['integerValue'].toString());
    }
    if (value.containsKey('doubleValue')) {
      final doubleValue = value['doubleValue'];
      return doubleValue is num ? doubleValue.toDouble() : null;
    }
    if (value.containsKey('booleanValue')) return value['booleanValue'];
    if (value.containsKey('timestampValue')) return value['timestampValue'];
    if (value.containsKey('nullValue')) return null;
    if (value['arrayValue'] is Map) {
      final values = (value['arrayValue'] as Map)['values'];
      if (values is! List) return const <Object?>[];
      return <Object?>[for (final item in values) _decodeValue(item)];
    }
    if (value['mapValue'] is Map) {
      final fields = (value['mapValue'] as Map)['fields'];
      if (fields is! Map) return const <String, dynamic>{};
      return <String, dynamic>{
        for (final entry in fields.entries)
          entry.key.toString(): _decodeValue(entry.value),
      };
    }
    return null;
  }
}

/// Translates any internal error into one of the generic failures.
AnimeFailure asFailure(Object error) => animeFailureFrom(error);
