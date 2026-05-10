import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:http/http.dart' as http;
import '../services/browser_url_filter.dart';
import '../services/auth_service.dart';

class InAppBrowserScreen extends StatefulWidget {
  final String? initialUrl;
  const InAppBrowserScreen({super.key, this.initialUrl});

  @override
  State<InAppBrowserScreen> createState() => _InAppBrowserScreenState();
}

class _InAppBrowserScreenState extends State<InAppBrowserScreen>
    with TickerProviderStateMixin {
  late InAppWebViewController webViewController;
  final TextEditingController _urlController = TextEditingController();
  String _currentUrl = '';
  bool _isLoading = false;
  bool _canGoBack = false;
  bool _canGoForward = false;
  double _pageProgress = 0;
  bool _isWhitelistSyncing = false;
  late TabController _tabController;
  
  // Video validation state
  String? _currentVideoId;
  String? _currentVideoUrl;
  String _validationStatus = ''; // '', 'Validating video', 'Restricted Content', 'Approved'
  bool _isVideoAllowed = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    
    // **ENABLE YOUTUBE CHANNEL RESTRICTION MODE**
    BrowserUrlFilter.youtubeChannelRestrictMode = true;
    debugPrint('✅ YouTube Channel Restriction Mode: ENABLED');
    
    if (widget.initialUrl != null) {
      _urlController.text = widget.initialUrl!;
      _currentUrl = widget.initialUrl!;
    } else {
      _urlController.text = 'https://www.youtube.com/@JagadguruKripaluJiMaharaj';
      _currentUrl = 'https://www.youtube.com/@JagadguruKripaluJiMaharaj';
    }

    // Sync whitelist from Google Sheet
    _syncWhitelist();
  }

  /// Sync whitelist from Google Sheet
  Future<void> _syncWhitelist() async {
    if (!mounted) return;

    setState(() {
      _isWhitelistSyncing = true;
    });

    final success = await BrowserUrlFilter.syncWhitelistFromGoogleSheet();

    if (mounted) {
      setState(() {
        _isWhitelistSyncing = false;
      });

      if (success) {
        debugPrint('✅ Whitelist synced successfully');
      } else {
        debugPrint(
          '⚠️ Could not sync whitelist from Google Sheet, using local list',
        );
      }
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    _tabController.dispose();
    // Clear channel context when leaving browser
    BrowserUrlFilter.setCurrentChannelContext(null);
    super.dispose();
  }

  /// Navigate to URL with proper validation
  Future<void> _navigateToUrl(String urlString) async {
    if (urlString.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please enter a URL')));
      return;
    }

    // Add https:// if no protocol is specified
    String finalUrl = urlString;
    if (!urlString.startsWith('http://') && !urlString.startsWith('https://')) {
      finalUrl = 'https://$urlString';
    }

    // Check if URL is allowed
    if (!BrowserUrlFilter.isUrlAllowed(finalUrl)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('This URL is blocked by administrator'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    try {
      await webViewController.loadUrl(
        urlRequest: URLRequest(url: WebUri(finalUrl)),
      );
      setState(() => _currentUrl = finalUrl);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading URL: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Secure Browser'),
          backgroundColor: Colors.blue,
          elevation: 0,
          bottom: TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: 'Browser', icon: Icon(Icons.language)),
              Tab(text: 'Channels', icon: Icon(Icons.subscriptions)),
            ],
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: [
            // Browser Tab
            Column(
              children: [
                // URL Bar
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    children: [
                      // Back Button
                      IconButton(
                        icon: const Icon(Icons.arrow_back),
                        onPressed:
                            _canGoBack
                                ? () async {
                                  await webViewController.goBack();
                                }
                                : null,
                      ),
                      // Forward Button
                      IconButton(
                        icon: const Icon(Icons.arrow_forward),
                        onPressed:
                            _canGoForward
                                ? () async {
                                  await webViewController.goForward();
                                }
                                : null,
                      ),
                      // Refresh Button
                      IconButton(
                        icon: const Icon(Icons.refresh),
                        onPressed: () async {
                          await webViewController.reload();
                        },
                      ),
                      // Expand URL Bar
                      Expanded(
                        child: GestureDetector(
                          onTap: () {
                            _urlController.selection = TextSelection(
                              baseOffset: 0,
                              extentOffset: _urlController.text.length,
                            );
                          },
                          child: TextField(
                            controller: _urlController,
                            decoration: InputDecoration(
                              hintText: 'Enter URL',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              isDense: true,
                              prefixIcon: const Icon(Icons.language, size: 20),
                            ),
                            onSubmitted: (value) {
                              _navigateToUrl(value);
                            },
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Go Button
                      FloatingActionButton.small(
                        onPressed: () {
                          _navigateToUrl(_urlController.text);
                        },
                        child: const Icon(Icons.arrow_forward),
                      ),
                    ],
                  ),
                ),
                // Info Bar
                if (_currentUrl.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _currentUrl,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                        if (_isLoading)
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                      ],
                    ),
                  ),
                // Video Information Labels
                if (_currentVideoUrl != null || _currentVideoId != null)
                  Container(
                    color: Colors.grey[100],
                    padding: const EdgeInsets.all(8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_currentVideoUrl != null)
                          Text(
                            'Video URL: $_currentVideoUrl',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        const SizedBox(height: 4),
                        if (_currentVideoId != null)
                          Text(
                            'Video ID: $_currentVideoId',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        const SizedBox(height: 4),
                        // Validation Status
                        if (_validationStatus.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: _validationStatus == 'Validating video'
                                  ? Colors.orange[100]
                                  : _validationStatus == 'Restricted Content'
                                      ? Colors.red[100]
                                      : Colors.green[100],
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_validationStatus == 'Validating video')
                                  const SizedBox(
                                    width: 14,
                                    height: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                else if (_validationStatus == 'Restricted Content')
                                  const Icon(
                                    Icons.block,
                                    size: 14,
                                    color: Colors.red,
                                  )
                                else
                                  const Icon(
                                    Icons.check_circle,
                                    size: 14,
                                    color: Colors.green,
                                  ),
                                const SizedBox(width: 6),
                                Text(
                                  _validationStatus,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: _validationStatus == 'Validating video'
                                        ? Colors.orange[700]
                                        : _validationStatus == 'Restricted Content'
                                            ? Colors.red[700]
                                            : Colors.green[700],
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                // WebView
                Expanded(
                  child: InAppWebView(
                    initialUrlRequest: URLRequest(url: WebUri(_currentUrl)),
                    initialSettings: InAppWebViewSettings(
                      useShouldOverrideUrlLoading: true,
                      useOnLoadResource: true,
                      mediaPlaybackRequiresUserGesture: false,
                      javaScriptEnabled: true,
                      domStorageEnabled: true,
                      allowContentAccess: true,
                      allowFileAccess: true,
                    ),
                    shouldOverrideUrlLoading: (controller, navigationAction) async {
                      final uri = navigationAction.request.url;
                      if (uri != null) {
                        final url = uri.toString();
                        final urlLower = url.toLowerCase();

                        // Check if it's a YouTube video URL
                        if ((urlLower.contains('youtube.com/watch') || 
                             urlLower.contains('youtu.be/')) &&
                            !urlLower.contains('youtube.com/results')) {
                          
                          // Extract video ID
                          String? videoId = _extractVideoIdFromUrl(url);
                          
                          if (videoId != null && videoId.isNotEmpty) {
                            // Update state with video info
                            setState(() {
                              _currentVideoUrl = url;
                              _currentVideoId = videoId;
                              _validationStatus = 'Validating video';
                              _isVideoAllowed = false;
                            });
                            
                            debugPrint('🎬 VIDEO INTERCEPTION: Checking video ID: $videoId');
                            
                            // Check database asynchronously
                            _validateVideoInBackground(videoId);
                            
                            // Allow the page to load initially
                            return NavigationActionPolicy.ALLOW;
                          }
                        } else {
                          // Non-video URL - clear video info
                          setState(() {
                            _currentVideoUrl = null;
                            _currentVideoId = null;
                            _validationStatus = '';
                            _isVideoAllowed = false;
                          });
                        }
                      }
                      return NavigationActionPolicy.ALLOW;
                    },
                    onWebViewCreated: (controller) async {
                      webViewController = controller;
                      debugPrint('✅ WebView created');
                    },
                    onLoadStart: (controller, url) async {
                      setState(() {
                        _isLoading = true;
                        _pageProgress = 0;
                      });
                    },
                    onLoadStop: (controller, url) async {
                      setState(() {
                        _isLoading = false;
                        _pageProgress = 1.0;
                        _currentUrl = url?.toString() ?? '';
                        _urlController.text = _currentUrl;
                      });

                      // Update navigation buttons
                      _updateNavigationButtons();
                    },
                    onProgressChanged: (controller, progress) {
                      setState(() {
                        _pageProgress = progress / 100;
                      });
                    },
                    onPageCommitVisible: (controller, url) {
                      final urlString = url?.toString() ?? '';
                      setState(() {
                        _currentUrl = urlString;
                        _urlController.text = _currentUrl;
                      });
                    },
                    onUpdateVisitedHistory: (controller, url, isReload) {
                      final urlString = url?.toString() ?? '';
                      setState(() {
                        _currentUrl = urlString;
                        _urlController.text = urlString;
                      });
                    },
                    onConsoleMessage: (controller, consoleMessage) {
                      debugPrint('Console: ${consoleMessage.message}');
                    },
                    onLoadError: (controller, url, code, message) {
                      _showErrorDialog('Load Error', 'Failed to load: $message');
                    },
                    onLoadHttpError: (controller, url, statusCode, description) {
                      _showErrorDialog(
                        'HTTP Error',
                        'Error $statusCode: $description',
                      );
                    },
                  ),
                ),
              ],
            ),
            // Channels Tab
            _buildChannelsTab(),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          heroTag: 'browserInfoFab',
          onPressed: () {
            _showUrlBlocklistDialog();
          },
          tooltip: 'Blocked URLs',
          child: const Icon(Icons.block),
        ),
      ),
    );
  }

  /// Build the channels tab with allowed YouTube channels
  Widget _buildChannelsTab() {
    final channels = BrowserUrlFilter.getAlwaysAllowedYouTubeChannels();

    if (channels.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.subscriptions, size: 64, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'No whitelisted channels',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: channels.length,
      itemBuilder: (context, index) {
        final channel = channels[index];
        final channelName = channel.replaceFirst('@', '');

        return Card(
          child: ListTile(
            leading: const Icon(Icons.play_circle_outline),
            title: Text(channel),
            subtitle: Text(channelName),
            onTap: () async {
              // Switch to browser tab first
              _tabController.animateTo(0);
              
              // Give the tab animation time to complete
              await Future.delayed(const Duration(milliseconds: 300));
              
              // Then navigate to the channel on YouTube
              final channelUrl =
                  'https://www.youtube.com/$channel';
              await _navigateToUrl(channelUrl);
            },
          ),
        );
      },
    );
  }



  /// Extract video ID from URL
  String? _extractVideoIdFromUrl(String url) {
    if (url.contains('youtube.com/watch')) {
      final uri = Uri.parse(url);
      return uri.queryParameters['v'];
    } else if (url.contains('youtu.be/')) {
      final match = RegExp(r'youtu\.be\/([^?&]+)').firstMatch(url);
      return match?.group(1);
    } else if (url.contains('youtube.com/embed/')) {
      final match = RegExp(r'\/embed\/([^?&]+)').firstMatch(url);
      return match?.group(1);
    }
    return null;
  }

  /// Validate video in background and show appropriate message
  Future<void> _validateVideoInBackground(String videoId) async {
    try {
      debugPrint('🎬 Checking video in database: $videoId');
      
      // Check database
      final isAllowed = await _checkVideoInDatabase(videoId);
      
      if (!mounted) return;
      
      if (isAllowed) {
        debugPrint('✅ VIDEO APPROVED: $videoId');
        setState(() {
          _validationStatus = '✅ Content Approved';
          _isVideoAllowed = true;
        });
        
        // Remove any blocking overlays
        _removeVideoBlockingOverlay();
      } else {
        debugPrint('❌ VIDEO BLOCKED: $videoId');
        setState(() {
          _validationStatus = 'Restricted Content';
          _isVideoAllowed = false;
        });
        
        // Inject blocking overlay into the webpage
        _injectVideoBlockingOverlay();
      }
    } catch (e) {
      debugPrint('❌ Error validating video: $e');
      setState(() {
        _validationStatus = 'Restricted Content';
        _isVideoAllowed = false;
      });
      _injectVideoBlockingOverlay();
    }
  }

  /// Inject blocking overlay into the webpage to prevent playback
  Future<void> _injectVideoBlockingOverlay() async {
    try {
      final blockingScript = '''
      (function() {
        // Create blocking overlay
        var existingBlocker = document.getElementById('__videoBlocker');
        if (existingBlocker) existingBlocker.remove();
        
        var blocker = document.createElement('div');
        blocker.id = '__videoBlocker';
        blocker.style.cssText = 'position: fixed; top: 0; left: 0; width: 100%; height: 100%; background: rgba(0, 0, 0, 0.95); z-index: 99999; display: flex; align-items: center; justify-content: center;';
        
        var message = document.createElement('div');
        message.style.cssText = 'text-align: center; color: white; font-family: Arial, sans-serif;';
        message.innerHTML = '<h1 style="color: #ff4444; font-size: 32px; margin: 0;">⛔</h1><p style="font-size: 18px; font-weight: bold; margin: 20px 0 0 0;">Restricted Content</p><p style="font-size: 14px; color: #cccccc; margin: 10px 0 0 0;">This video is not authorized for playback</p>';
        
        blocker.appendChild(message);
        document.body.appendChild(blocker);
        
        // Lock the page
        if (document.body) {
          document.body.style.overflow = 'hidden';
          document.body.style.pointerEvents = 'none';
        }
        
        console.log('[Video Blocker] Blocking overlay injected');
      })();
      ''';
      
      await webViewController.evaluateJavascript(source: blockingScript);
    } catch (e) {
      debugPrint('Error injecting blocking overlay: $e');
    }
  }

  /// Remove blocking overlay from the webpage
  Future<void> _removeVideoBlockingOverlay() async {
    try {
      final unblockingScript = '''
      (function() {
        var blocker = document.getElementById('__videoBlocker');
        if (blocker) blocker.remove();
        
        if (document.body) {
          document.body.style.overflow = '';
          document.body.style.pointerEvents = '';
        }
        
        console.log('[Video Blocker] Blocking overlay removed');
      })();
      ''';
      
      await webViewController.evaluateJavascript(source: unblockingScript);
    } catch (e) {
      debugPrint('Error removing blocking overlay: $e');
    }
  }

  /// **CONTINUOUS URL MONITORING** - Check address bar every 500ms




  /// Check if video exists in youtube_videos table
  Future<bool> _checkVideoInDatabase(String videoId) async {
    try {
      // Call your backend API
      // Example: GET /api/youtube-videos/check?youtube_id=VIDEO_ID
      final response = await _makeApiCall(
        '/api/youtube-videos/check',
        queryParams: {'youtube_id': videoId},
      );
      
      if (response != null) {
        final exists = response['exists'] ?? false;
        debugPrint('✅ Database check result for $videoId: $exists');
        return exists;
      }
      
      debugPrint('❌ No response from database check for $videoId');
      return false;
    } catch (e) {
      debugPrint('❌ Error checking video in database: $e');
      return false;
    }
  }

  /// Make API call to backend
  Future<Map<String, dynamic>?> _makeApiCall(
    String endpoint, {
    Map<String, String>? queryParams,
  }) async {
    try {
      // Use AuthService base URL
      String url = '${AuthService.baseUrl}$endpoint';
      
      if (queryParams != null) {
        final queryString = queryParams.entries
            .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
            .join('&');
        url += '?$queryString';
      }
      
      debugPrint('🔗 Checking video at: $url');
      
      final response = await http.get(Uri.parse(url));
      
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
      
      debugPrint('⚠️ API response: ${response.statusCode}');
      return null;
    } catch (e) {
      debugPrint('API call error: $e');
      return null;
    }
  }

  Future<void> _updateNavigationButtons() async {
    final canGoBack = await webViewController.canGoBack() ?? false;
    final canGoForward = await webViewController.canGoForward() ?? false;

    setState(() {
      _canGoBack = canGoBack;
      _canGoForward = canGoForward;
    });
  }

  /// Handle back button
  Future<bool> _onWillPop() async {
    if (_canGoBack) {
      await webViewController.goBack();
      return false;
    }
    return true;
  }

  /// Show error dialog
  void _showErrorDialog(String title, String message) {
    if (!mounted) return;

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
    );
  }

  /// Show blocked URLs info dialog
  void _showUrlBlocklistDialog() {
    final whitelistInfo = BrowserUrlFilter.getWhitelistInfo();
    final dynamicWhitelist = BrowserUrlFilter.getDynamicWhitelist();

    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Browser Restrictions'),
            content: SizedBox(
              width: double.maxFinite,
              child: ListView(
                children: [
                  // Sync status
                  if (_isWhitelistSyncing)
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Row(
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Syncing whitelist from Google Sheet...',
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (!_isWhitelistSyncing && dynamicWhitelist.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '✅ ${dynamicWhitelist.length} whitelist entries from Google Sheet',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  const SizedBox(height: 16),

                  const Text(
                    'Blocked Domains:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  ...BrowserUrlFilter.getBlockedDomains()
                      .map(
                        (domain) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.block,
                                color: Colors.red,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Expanded(child: Text(domain)),
                            ],
                          ),
                        ),
                      )
                      ,
                  const SizedBox(height: 16),

                  // Google Sheet Whitelist
                  if (dynamicWhitelist.isNotEmpty) ...[
                    const Text(
                      'Google Sheet Whitelist:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ...dynamicWhitelist.map(
                            (entry) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.check_circle,
                                    color: Colors.green,
                                    size: 16,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          entry['name'] ?? 'Unknown',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          entry['url'] ?? '',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Colors.grey,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // YouTube Channel Restrictions
                  if (BrowserUrlFilter.isYouTubeRestrictionEnabled()) ...[
                    const Text(
                      'YouTube Channel Restrictions:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.deepOrange,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.deepOrange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '⚠️ YouTube is restricted to these channels only:',
                            style: TextStyle(
                              fontStyle: FontStyle.italic,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 8),
                          // Hardcoded always-allowed channels
                          const Text(
                            'Always Allowed:',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.deepOrange,
                            ),
                          ),
                          const SizedBox(height: 4),
                          ...BrowserUrlFilter.getAlwaysAllowedYouTubeChannels()
                              .map(
                                (channel) => Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 2,
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.check_circle,
                                        color: Colors.deepOrange,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          channel,
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          // Dynamic channels from Google Sheet
                          if (BrowserUrlFilter.getDynamicYouTubeChannels()
                              .isNotEmpty) ...[
                            const SizedBox(height: 8),
                            const Text(
                              'From Google Sheet:',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Colors.green,
                              ),
                            ),
                            const SizedBox(height: 4),
                            ...BrowserUrlFilter.getDynamicYouTubeChannels().map(
                              (entry) => Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 2,
                                ),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.check_circle,
                                      color: Colors.green,
                                      size: 16,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            entry['name'] ?? 'Unknown',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          Text(
                                            entry['url'] ?? '',
                                            style: const TextStyle(
                                              fontSize: 10,
                                              color: Colors.grey,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  const Text(
                    'Allowed Domains:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ...BrowserUrlFilter.getAllowedDomains()
                      .take(5)
                      .map(
                        (domain) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.check_circle,
                                color: Colors.green,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Expanded(child: Text(domain)),
                            ],
                          ),
                        ),
                      )
                      ,
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
    );
  }

  void debugPrint(String message) {
    print('[InAppBrowser] $message');
  }
}
