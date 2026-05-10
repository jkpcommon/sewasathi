import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/asset_model.dart';
import 'auth_service.dart';

class AssetService {
  /// Fetch asset by assetId
  static Future<Asset?> fetchAssetById(String assetId) async {
    final response = await http.get(
      _uri('/api/assets/$assetId'),
      headers: AuthService.getAuthHeaders(),
    );
    if (response.statusCode == 200) {
      final data = _processResponse(response);
      if (data is Map && (data['asset'] != null || data['data'] != null)) {
        final assetData = data['asset'] ?? data['data'];
        if (assetData is Map<String, dynamic>) {
          return Asset.fromJson(assetData);
        } else if (assetData is Map) {
          return Asset.fromJson(Map<String, dynamic>.from(assetData));
        }
      } else if (data is Map) {
        return Asset.fromJson(Map<String, dynamic>.from(data));
      }
    }
    return null;
  }

  static String get _baseUrl => AuthService.baseUrl;
  static Uri _uri(String path) => Uri.parse('$_baseUrl$path');

  /// Helper to handle standard response validation and logging
  static dynamic _processResponse(http.Response response) {
    if (response.statusCode == 401) {
      throw Exception('Unauthorized - please login again');
    }
    if (response.statusCode == 500) {
      print("SERVER ERROR 500: \\${response.body}");
      throw Exception('Server Error: The backend crashed. Check Laravel logs.');
    }
    try {
      return json.decode(response.body);
    } catch (e) {
      print("JSON DECODE ERROR: \\$e");
      print("RAW BODY THAT FAILED: \\${response.body}");
      throw Exception('Backend returned invalid data format.');
    }
  }

  static Future<List<Asset>> fetchAssets() async {
    final response = await http.get(
      _uri('/api/assets'),
      headers: AuthService.getAuthHeaders(),
    );
    final data = _processResponse(response);
    print('DEBUG: /api/assets response:');
    print(data);
    List<dynamic> list;
    if (data is List) {
      list = data;
    } else if (data is Map && data['assets'] != null) {
      list = data['assets'];
    } else {
      list = [];
    }
    return list.map((e) => Asset.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<List<Asset>> fetchMyAssets() async => fetchAssets();

  static Future<Asset> createAsset(Asset asset) async {
    final response = await http.post(
      _uri('/api/assets'),
      headers: AuthService.getAuthHeaders(),
      body: json.encode(asset.toJson()),
    );
    final data = _processResponse(response);
    final assetData =
        (data is Map && data['asset'] != null) ? data['asset'] : data;
    return Asset.fromJson(assetData as Map<String, dynamic>);
  }

  static Future<Asset> updateAsset(String assetId, Asset asset) async {
    final response = await http.put(
      _uri('/api/assets/$assetId'),
      headers: AuthService.getAuthHeaders(),
      body: json.encode(asset.toJson()),
    );
    final data = _processResponse(response);
    final assetData =
        (data is Map && data['asset'] != null) ? data['asset'] : data;
    return Asset.fromJson(assetData as Map<String, dynamic>);
  }

  static Future<void> deleteAsset(String assetId) async {
    final response = await http.delete(
      _uri('/api/assets/$assetId'),
      headers: AuthService.getAuthHeaders(),
    );
    _processResponse(response);
  }

  /// Fetch next available assetid from backend
  static Future<int?> getNextAssetId() async {
    final response = await http.get(
      _uri('/api/assets/nextid'),
      headers: AuthService.getAuthHeaders(),
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data is Map && data['next_assetid'] != null) {
        return int.tryParse(data['next_assetid'].toString());
      }
    }
    return null;
  }

  /// Search kirtan titles by extracting from assets and filtering client-side
  /// This works immediately without needing backend changes
  static Future<List<Map<String, String>>> searchKirtanTitles(
    String query,
  ) async {
    try {
      if (query.isEmpty) return [];

      final queryLower = query.toLowerCase();
      print('🔍 Searching titles from assets for: "$query"');

      // Try new endpoint first (if deployed), fallback to assets
      try {
        final uri = _uri('/api/keertan-titles');
        print('🔗 Trying: $uri');

        final response = await http
            .get(uri, headers: AuthService.getAuthHeaders())
            .timeout(const Duration(seconds: 5));

        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          final List<dynamic> allTitles = data['data'] ?? data ?? [];

          if (allTitles.isNotEmpty) {
            print('✅ Got titles from /api/keertan-titles');

            // Filter client-side
            final results =
                allTitles
                    .where((item) {
                      final title =
                          (item['keertan_title'] ?? '')
                              .toString()
                              .toLowerCase();
                      final code =
                          (item['keertan_code'] ?? '').toString().toLowerCase();
                      return title.contains(queryLower) ||
                          code.contains(queryLower);
                    })
                    .map((item) {
                      final title = (item['keertan_title'] ?? '').toString();
                      final code = (item['keertan_code'] ?? '').toString();
                      return {
                        'title': title,
                        'code': code,
                        'display': title.isNotEmpty ? '$title ($code)' : '',
                      };
                    })
                    .toList();

            print('✨ Found ${results.length} matches');
            return results;
          }
        }
      } catch (e) {
        print('⚠️ /api/keertan-titles not available, falling back to assets');
      }

      // Fallback: Extract unique kirtan names from assets
      print('📦 Fetching all assets to extract kirtan names...');
      final response = await http
          .get(_uri('/api/assets'), headers: AuthService.getAuthHeaders())
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final List<dynamic> assets = data['data'] ?? data ?? [];

        // Extract unique kirtan names from assets
        final Set<String> uniqueTitles = {};
        final Map<String, String> titleToCode = {};

        for (var asset in assets) {
          final kirtanName =
              (asset['Kirtan_name'] ?? asset['kirtan_name'] ?? '')
                  .toString()
                  .trim();
          if (kirtanName.isNotEmpty) {
            uniqueTitles.add(kirtanName);
            // Try to get code from asset
            if (asset['kirtan_code'] != null) {
              titleToCode[kirtanName] = asset['kirtan_code'].toString();
            }
          }
        }

        print(
          '✅ Extracted ${uniqueTitles.length} unique kirtan names from ${assets.length} assets',
        );

        // Filter for query
        final results =
            uniqueTitles
                .where((title) => title.toLowerCase().contains(queryLower))
                .map((title) {
                  final code = titleToCode[title] ?? '';
                  return {
                    'title': title,
                    'code': code,
                    'display': code.isNotEmpty ? '$title ($code)' : title,
                  };
                })
                .toList();

        print('✨ Found ${results.length} matches for "$query"');
        return results;
      }

      print('❌ Failed to fetch assets, status: ${response.statusCode}');
      return [];
    } catch (e) {
      print('❌ Exception in searchKirtanTitles: $e');
      return [];
    }
  }
}
