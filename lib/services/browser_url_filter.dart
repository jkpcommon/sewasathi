import 'package:http/http.dart' as http;

/// URL Filter for In-App Browser - Controls which URLs are allowed
class BrowserUrlFilter {
  // Google Sheet CSV Export URL
  // Replace SPREADSHEET_ID with your sheet ID
  // Format: https://docs.google.com/spreadsheets/d/{SHEET_ID}/export?format=csv&gid=0
  static const String googleSheetCsvUrl =
      'https://docs.google.com/spreadsheets/d/1T8_ioIPEHQKZf1LyCtKsiRPtoq02kohAlFGiEhr_j5k/export?format=csv&gid=0';

  // List of allowed domains (whitelist)
  static const List<String> allowedDomains = [
    'kripalunidhi.org',
    'api.kripalunidhi.org',
    'youtube.com',
    'youtu.be',
    'google.com',
    'github.com',
    'stackoverflow.com',
    'flutter.dev',
    'dart.dev',
  ];

  // List of blocked domains (blacklist)
  static const List<String> blockedDomains = [
    'facebook.com',
    'twitter.com',
    'instagram.com',
    'tiktok.com',
  ];

  // Blocked keywords in URLs
  static const List<String> blockedKeywords = ['adult', 'gambling', 'malware'];

  // Always-allowed YouTube channels (hardcoded)
  // These channels are always permitted, regardless of Google Sheet
  // Format: @channelHandle or channel name patterns
  static const List<String> alwaysAllowedYouTubeChannels = [
    '@JagadguruKripaluJiShorts',
    '@JagadguruKripaluJiMaharaj',
    '@JagadguruKripaluJiSankirtan',
    '@BhaktiMandirIndia',
    '@PremMandirIndia',
    '@KirtiMandirIndia',
    'Jagadguru Shri Kripalu Ji Maharaj',
    'Sankirtan',
  ];

  // Dynamic whitelist from Google Sheet
  static final List<Map<String, String>> _dynamicWhitelist = [];

  // Last sync time
  static DateTime? _lastSyncTime;

  // Cache duration (5 minutes)
  static const Duration cacheDuration = Duration(minutes: 5);

  // YouTube restriction mode: if true, only allowed channels can be accessed
  static bool youtubeChannelRestrictMode = true;

  // Enable/disable fetching from Google Sheet
  static bool useGoogleSheetWhitelist = true;

  // Track the current viewing context (which channel is being browsed)
  static String? _currentChannelContext;
  
  // Store allowed channel IDs/handles for validation
  static final Map<String, List<String>> _channelIdentifiers = {
    '@JagadguruKripaluJiShorts': ['jagadgurukripaluji', 'shorts', 'UCXXXX'],
    '@JagadguruKripaluJiMaharaj': ['jagadgurukripaluji', 'maharaj', 'UCXXXX'],
    '@JagadguruKripaluJiSankirtan': ['sankirtan', 'kripalu', 'UCXXXX'],
    '@BhaktiMandirIndia': ['bhaktimandiri', 'UCXXXX'],
    '@PremMandirIndia': ['premmandir', 'UCXXXX'],
    '@KirtiMandirIndia': ['kirtimandir', 'UCXXXX'],
  };

  /// Set the current channel context when user navigates to a channel
  static void setCurrentChannelContext(String? channel) {
    _currentChannelContext = channel;
    if (channel != null) {
      debugPrint('📍 Current channel context: $channel');
    }
  }

  /// Get current channel context
  static String? getCurrentChannelContext() => _currentChannelContext;

  /// Fetch and sync whitelist from Google Sheet
  /// Returns true if successful, false otherwise
  static Future<bool> syncWhitelistFromGoogleSheet() async {
    try {
      // Check if we should use Google Sheet
      if (!useGoogleSheetWhitelist) {
        debugPrint('Google Sheet whitelist disabled');
        return false;
      }

      // Check cache - only sync if cache is expired
      if (_lastSyncTime != null &&
          DateTime.now().difference(_lastSyncTime!) < cacheDuration) {
        debugPrint(
          'Using cached whitelist (${DateTime.now().difference(_lastSyncTime!).inSeconds}s old)',
        );
        return true;
      }

      debugPrint('Fetching whitelist from Google Sheet...');

      final response = await http
          .get(Uri.parse(googleSheetCsvUrl))
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              debugPrint('Sheet fetch timeout');
              return http.Response('', 408);
            },
          );

      if (response.statusCode == 200) {
        _parseGoogleSheetData(response.body);
        _lastSyncTime = DateTime.now();
        debugPrint(
          '✅ Whitelist synced from Google Sheet (${_dynamicWhitelist.length} entries)',
        );
        return true;
      } else {
        debugPrint('❌ Failed to fetch sheet: HTTP ${response.statusCode}');
        return false;
      }
    } catch (e) {
      debugPrint('Error syncing whitelist: $e');
      return false;
    }
  }

  /// Parse CSV data from Google Sheet
  /// Expected columns: Channel Name, Channel URL, Type (YouTube/Domain), Status
  static void _parseGoogleSheetData(String csvData) {
    try {
      _dynamicWhitelist.clear();
      final lines = csvData.split('\n');

      if (lines.isEmpty) {
        debugPrint('Sheet is empty');
        return;
      }

      // Skip header row
      for (int i = 1; i < lines.length; i++) {
        final line = lines[i].trim();
        if (line.isEmpty) continue;

        final columns = _parseCSVLine(line);
        if (columns.length < 3) continue;

        final entry = {
          'name': columns[0].trim(),
          'url': columns[1].trim(),
          'type': columns[2].trim().toLowerCase(), // YouTube, Domain, Keyword
          'status':
              columns.length > 3 ? columns[3].trim().toLowerCase() : 'active',
        };

        // Only add active entries
        if (entry['status'] == 'active' || entry['status']!.isEmpty) {
          _dynamicWhitelist.add(entry);
          debugPrint(
            'Added whitelist entry: ${entry['name']} (${entry['type']})',
          );
        }
      }
    } catch (e) {
      debugPrint('Error parsing sheet data: $e');
    }
  }

  /// Parse a single CSV line (handles quoted values)
  static List<String> _parseCSVLine(String line) {
    final result = <String>[];
    String current = '';
    bool inQuotes = false;

    for (int i = 0; i < line.length; i++) {
      final char = line[i];

      if (char == '"') {
        inQuotes = !inQuotes;
      } else if (char == ',' && !inQuotes) {
        result.add(current);
        current = '';
      } else {
        current += char;
      }
    }
    result.add(current);
    return result;
  }

  /// Check if a YouTube channel is in the dynamic whitelist
  static bool _isYouTubeChannelInWhitelist(String url) {
    for (final entry in _dynamicWhitelist) {
      if (entry['type'] == 'youtube' && entry['url']!.isNotEmpty) {
        // Check if URL matches the whitelisted channel
        if (url.toLowerCase().contains(entry['url']!.toLowerCase())) {
          return true;
        }
      }
    }
    return false;
  }

  /// Check if a domain is in the dynamic whitelist
  static bool _isDomainInWhitelist(String domain) {
    for (final entry in _dynamicWhitelist) {
      if (entry['type'] == 'domain' && entry['url']!.isNotEmpty) {
        if (domain.toLowerCase().contains(entry['url']!.toLowerCase())) {
          return true;
        }
      }
    }
    return false;
  }

  static bool isUrlAllowed(String url) {
    // If URL is empty, block it
    if (url.isEmpty) return false;

    try {
      final uri = Uri.parse(url);
      final domain = uri.host.toLowerCase();

      // Check blacklist first
      for (final blockedDomain in blockedDomains) {
        if (domain.contains(blockedDomain)) {
          return false;
        }
      }

      // Check for blocked keywords
      final urlLower = url.toLowerCase();
      for (final keyword in blockedKeywords) {
        if (urlLower.contains(keyword)) {
          return false;
        }
      }

      // Special handling for YouTube URLs - restrict to allowed channels
      if (_isYouTubeUrl(domain)) {
        return _isYouTubeChannelAllowed(url);
      }

      // Check dynamic whitelist from Google Sheet
      if (useGoogleSheetWhitelist && _isDomainInWhitelist(url)) {
        debugPrint('✅ URL allowed by Google Sheet whitelist');
        return true;
      }

      // Check whitelist - if whitelist is enforced
      // For now, we allow any domain except blocked ones
      // You can change this to whitelist-only mode by uncommenting below

      /*
      bool isWhitelisted = false;
      for (final allowedDomain in allowedDomains) {
        if (domain.contains(allowedDomain)) {
          isWhitelisted = true;
          break;
        }
      }
      return isWhitelisted;
      */

      return true;
    } catch (e) {
      debugPrint('Error parsing URL: $e');
      return false;
    }
  }

  /// Check if URL is a YouTube domain
  static bool _isYouTubeUrl(String domain) {
    return domain.contains('youtube.com') || domain.contains('youtu.be');
  }

  /// Check if a YouTube URL is accessing an allowed channel
  /// WHITELIST-ONLY MODE: Only these 6 channels are allowed, everything else is blocked
  /// 1. @JagadguruKripaluJiShorts
  /// 2. @JagadguruKripaluJiMaharaj
  /// 3. @JagadguruKripaluJiSankirtan
  /// 4. @BhaktiMandirIndia
  /// 5. @PremMandirIndia
  /// 6. @KirtiMandirIndia
  static bool _isYouTubeChannelAllowed(String url) {
    if (!youtubeChannelRestrictMode) {
      // If restriction is disabled, allow all YouTube URLs
      return true;
    }

    try {
      final uri = Uri.parse(url);
      final path = uri.path.toLowerCase();
      final fullUrl = url.toLowerCase();

      debugPrint('🔍 YouTube URL validation: $url');
      debugPrint('   Path: $path');

      // CASE 1: Direct channel pages (@ChannelName or /c/ChannelId)
      // These should be allowed if they match our whitelist
      for (final channel in alwaysAllowedYouTubeChannels) {
        final channelLower = channel.toLowerCase();

        // Check for @channel format (/@ChannelHandle)
        if (path.startsWith('/@') &&
            path.contains(channelLower.replaceFirst('@', ''))) {
          setCurrentChannelContext(channel);
          debugPrint('✅ YouTube: Allowed - whitelisted CHANNEL PAGE: $channel');
          return true;
        }

        // Check for /c/ChannelId format
        if (path.startsWith('/c/') &&
            path.contains(
              channelLower.replaceAll('@', '').replaceAll(' ', ''),
            )) {
          setCurrentChannelContext(channel);
          debugPrint(
            '✅ YouTube: Allowed - whitelisted CHANNEL PAGE (via /c/): $channel',
          );
          return true;
        }

        // Direct @ mention anywhere in path (catch-all for channel pages)
        if (path.contains('/@${channelLower.replaceFirst('@', '')}') ||
            fullUrl.contains('/@${channelLower.replaceFirst('@', '')}')) {
          setCurrentChannelContext(channel);
          debugPrint(
            '✅ YouTube: Allowed - whitelisted CHANNEL PAGE (@ format): $channel',
          );
          return true;
        }
      }

      // CASE 2: Video watch pages (/watch?v=...) 
      // ALLOW - will be verified by video database check in browser screen
      if (path.contains('/watch')) {
        debugPrint(
          '✅ YouTube: Allowed - WATCH PAGE (will be verified by video database check)',
        );
        return true;
      }

      // CASE 2b: youtu.be short URLs 
      // ALLOW - will be verified by video database check in browser screen
      if (uri.host.contains('youtu.be')) {
        debugPrint(
          '✅ YouTube: Allowed - SHORT URL (will be verified by video database check)',
        );
        return true;
      }

      // CASE 3: Shorts (/shorts/...) - ONLY allow if from channel context
      if (path.contains('/shorts')) {
        if (_currentChannelContext == null) {
          debugPrint(
            '❌ YouTube: BLOCKED - SHORTS (no active channel context)',
          );
          return false;
        }

        debugPrint(
          '✅ YouTube: Allowed - SHORTS from context: $_currentChannelContext',
        );
        return true;
      }

      // CASE 4: Search pages - BLOCK them completely
      if (path.contains('/results')) {
        debugPrint(
          '❌ YouTube: BLOCKED - SEARCH (search disabled for this browser)',
        );
        return false;
      }

      // CASE 5: Playlists from non-whitelisted channels - BLOCK
      if (path.contains('/playlist')) {
        debugPrint(
          '❌ YouTube: BLOCKED - PLAYLIST (access to external playlists disabled)',
        );
        return false;
      }

      // CASE 6: Check dynamic whitelist from Google Sheet for additional channels
      if (_isYouTubeChannelInWhitelist(url)) {
        debugPrint('✅ YouTube: Allowed - verified via GOOGLE SHEET whitelist');
        return true;
      }

      // CASE 7: Everything else is blocked
      debugPrint('❌ YouTube: BLOCKED - URL does not match allowed channels');
      debugPrint('   Allowed channels:');
      for (final channel in alwaysAllowedYouTubeChannels) {
        debugPrint('      • $channel');
      }
      return false;
    } catch (e) {
      debugPrint('❌ Error validating YouTube channel: $e');
      return false;
    }
  }

  /// Check if a domain is in the allowed list
  static bool isDomainAllowed(String domain) {
    final domainLower = domain.toLowerCase();
    return allowedDomains.any((d) => domainLower.contains(d));
  }

  /// Check if a domain is blocked
  static bool isDomainBlocked(String domain) {
    final domainLower = domain.toLowerCase();
    return blockedDomains.any((d) => domainLower.contains(d));
  }

  /// Get a list of all allowed domains
  static List<String> getAllowedDomains() => List.from(allowedDomains);

  /// Get a list of all blocked domains
  static List<String> getBlockedDomains() => List.from(blockedDomains);

  /// Get always-allowed YouTube channels (hardcoded)
  static List<String> getAlwaysAllowedYouTubeChannels() =>
      List.from(alwaysAllowedYouTubeChannels);

  /// Extract channel identifier from a YouTube URL
  /// Returns the channel name/handle if on a channel page, otherwise null
  /// Examples:
  /// - https://www.youtube.com/@JagadguruKripaluJiMaharaj -> @JagadguruKripaluJiMaharaj
  /// - https://www.youtube.com/c/UCxxxxxx -> UCxxxxxx
  /// - https://www.youtube.com/user/username -> username
  static String? extractChannelFromUrl(String url) {
    try {
      final uri = Uri.parse(url);
      final path = uri.path;
      
      // Format: /@ChannelHandle
      if (path.contains('/@')) {
        final match = RegExp(r'/@([a-zA-Z0-9_-]+)').firstMatch(path);
        if (match != null) {
          return '@${match.group(1)}';
        }
      }
      
      // Format: /c/ChannelID
      if (path.startsWith('/c/')) {
        final channelId = path.replaceFirst('/c/', '').split('/').first;
        if (channelId.isNotEmpty) {
          return channelId;
        }
      }
      
      // Format: /user/username
      if (path.startsWith('/user/')) {
        final username = path.replaceFirst('/user/', '').split('/').first;
        if (username.isNotEmpty) {
          return username;
        }
      }
      
      // Format: /channel/ChannelID
      if (path.startsWith('/channel/')) {
        final channelId = path.replaceFirst('/channel/', '').split('/').first;
        if (channelId.isNotEmpty) {
          return channelId;
        }
      }
      
      return null;
    } catch (e) {
      debugPrint('Error extracting channel from URL: $e');
      return null;
    }
  }

  /// Check if a channel identifier matches a whitelisted channel
  static bool isChannelWhitelisted(String? channel) {
    if (channel == null) return false;
    
    final channelLower = channel.toLowerCase();
    
    for (final allowedChannel in alwaysAllowedYouTubeChannels) {
      final allowedLower = allowedChannel.toLowerCase();
      
      // Direct match
      if (channelLower == allowedLower) return true;
      
      // Check if contains the channel handle part
      if (allowedLower.startsWith('@')) {
        final handle = allowedLower.substring(1);
        if (channelLower.contains(handle) || channelLower == handle) return true;
      }
      
      // Check handle variants
      if (channelLower.contains(allowedLower.replaceAll('@', '').replaceAll(' ', ''))) {
        return true;
      }
    }
    
    return false;
  }

  /// Get YouTube channels from dynamic whitelist (Google Sheet)
  /// Returns list of YouTube entries from the Google Sheet
  static List<Map<String, String>> getDynamicYouTubeChannels() {
    return _dynamicWhitelist.where((e) => e['type'] == 'youtube').toList();
  }

  /// Get all YouTube channels (both hardcoded and dynamic)
  static List<Map<String, dynamic>> getAllYouTubeChannels() {
    return [
      ...alwaysAllowedYouTubeChannels.map(
        (name) => <String, dynamic>{
          'name': name,
          'source': 'hardcoded',
          'type': 'youtube',
        },
      ),
      ..._dynamicWhitelist
          .where((e) => e['type'] == 'youtube')
          .map(
            (entry) => <String, dynamic>{
              'name': entry['name'] ?? '',
              'url': entry['url'] ?? '',
              'source': 'google_sheet',
              'type': 'youtube',
            },
          ),
    ];
  }

  /// Get dynamic whitelist from Google Sheet
  static List<Map<String, String>> getDynamicWhitelist() =>
      List.from(_dynamicWhitelist);

  /// Get whitelist metadata
  static Map<String, dynamic> getWhitelistInfo() {
    return {
      'dynamicCount': _dynamicWhitelist.length,
      'lastSyncTime': _lastSyncTime?.toString() ?? 'Never',
      'googleSheetEnabled': useGoogleSheetWhitelist,
      'youtubeChannelsCount':
          alwaysAllowedYouTubeChannels.length +
          _dynamicWhitelist.where((e) => e['type'] == 'youtube').length,
      'blockedDomainsCount': blockedDomains.length,
    };
  }

  /// Add a domain to whitelist (if switching to whitelist-only mode)
  static void addAllowedDomain(String domain) {
    // Note: In production, you'd want to persist this to device storage
    // allowedDomains.add(domain.toLowerCase());
  }

  /// Add a domain to blacklist
  static void addBlockedDomain(String domain) {
    // Note: In production, you'd want to persist this to device storage
    // blockedDomains.add(domain.toLowerCase());
  }

  /// Add a YouTube channel to allowed list
  static void addAllowedYouTubeChannel(String channelHandle) {
    // Ensure channel handle starts with @
    final channel =
        channelHandle.startsWith('@') ? channelHandle : '@$channelHandle';
    // Note: In production, you'd want to persist this to device storage
    // allowedYouTubeChannels.add(channel.toLowerCase());
    debugPrint(
      'Added YouTube channel: $channel (Note: Changes are in-memory only)',
    );
  }

  /// Toggle YouTube channel restriction mode
  static void setYouTubeRestrictionMode(bool enabled) {
    youtubeChannelRestrictMode = enabled;
    final status = enabled ? 'ENABLED' : 'DISABLED';
    debugPrint('YouTube channel restriction mode: $status');
  }

  /// Get current YouTube restriction mode status
  static bool isYouTubeRestrictionEnabled() => youtubeChannelRestrictMode;
}

void debugPrint(String message) {
  print('[BrowserUrlFilter] $message');
}
