import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class WebViewScreen extends StatefulWidget {
  final String title;
  final String url;
  final Color backgroundColor;

  const WebViewScreen({
    super.key,
    required this.title,
    required this.url,
    this.backgroundColor = Colors.white,
  });

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController _controller;
  bool _loading = true;
  bool _hasError = false;
  String _errorMessage = '';
  int _loadingProgress = 0;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(widget.backgroundColor)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (int progress) {
            if (!mounted) return;
            setState(() => _loadingProgress = progress);
          },
          onPageStarted: (String url) {
            if (!mounted) return;
            setState(() {
              _loading = true;
              _hasError = false;
            });
          },
          onPageFinished: (String url) {
            if (!mounted) return;
            setState(() => _loading = false);
          },
          onWebResourceError: (WebResourceError error) {
            debugPrint('WebView error: ${error.description}');
            if (!mounted) return;
            // Only show error on main-frame failures to avoid flakes on sub-resources.
            if (error.isForMainFrame ?? true) {
              setState(() {
                _loading = false;
                _hasError = true;
                _errorMessage = error.description;
              });
            }
          },
          onNavigationRequest: (NavigationRequest request) {
            return NavigationDecision.navigate;
          },
        ),
      );

    _load();
  }

  void _load() {
    try {
      _controller.loadRequest(Uri.parse(widget.url));
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _hasError = true;
        _errorMessage = e.toString();
      });
    }
  }

  Future<bool> _handleBack() async {
    if (await _controller.canGoBack()) {
      await _controller.goBack();
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final bool isLight = widget.backgroundColor.computeLuminance() > 0.5;
    final Color fg = isLight ? Colors.black : Colors.white;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? _) async {
        if (didPop) return;
        final NavigatorState navigator = Navigator.of(context);
        final bool shouldPop = await _handleBack();
        if (shouldPop && mounted) {
          navigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: widget.backgroundColor,
        appBar: AppBar(
          backgroundColor: widget.backgroundColor,
          foregroundColor: fg,
          elevation: 1,
          title: Text(
            widget.title,
            style: TextStyle(color: fg, fontWeight: FontWeight.w700),
          ),
          leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: fg),
            onPressed: () async {
              final NavigatorState navigator = Navigator.of(context);
              final bool shouldPop = await _handleBack();
              if (shouldPop && mounted) navigator.pop();
            },
          ),
        ),
        body: SafeArea(
          child: Stack(
            children: <Widget>[
              WebViewWidget(controller: _controller),
              if (_loading && !_hasError)
                LinearProgressIndicator(
                  value: _loadingProgress <= 0 ? null : _loadingProgress / 100.0,
                  minHeight: 3,
                  backgroundColor: Colors.transparent,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFFFFB300),
                  ),
                ),
              if (_hasError)
                Container(
                  color: widget.backgroundColor,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(Icons.wifi_off_rounded, color: fg, size: 42),
                      const SizedBox(height: 12),
                      Text(
                        'Unable to load the page',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: fg,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Please check your internet connection and try again.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: fg.withValues(alpha: 0.7), fontSize: 14),
                      ),
                      if (kDebugMode && _errorMessage.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 8),
                        Text(
                          _errorMessage,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: fg.withValues(alpha: 0.5), fontSize: 12),
                        ),
                      ],
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: () {
                          setState(() {
                            _hasError = false;
                            _loading = true;
                          });
                          _load();
                        },
                        icon: Icon(Icons.refresh, color: fg),
                        label: Text('Retry', style: TextStyle(color: fg)),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: fg.withValues(alpha: 0.6)),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
