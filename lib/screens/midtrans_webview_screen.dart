import 'dart:async';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Hasil pembayaran Midtrans dari WebView.
enum MidtransResult { finish, pending, error, cancelled }

class MidtransWebViewScreen extends StatefulWidget {
  const MidtransWebViewScreen({super.key, required this.snapUrl});

  final String snapUrl;

  @override
  State<MidtransWebViewScreen> createState() => _MidtransWebViewScreenState();
}

class _MidtransWebViewScreenState extends State<MidtransWebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;
  Timer? _loadingTimer;

  static const _background = Color(0xFF0A0F1C);
  static const _primary = Color(0xFF00D4FF);

  MidtransResult _resultFromUrl(String url) {
    if (url.contains('/finish')) return MidtransResult.finish;
    if (url.contains('/pending')) return MidtransResult.pending;
    if (url.contains('/error')) return MidtransResult.error;
    return MidtransResult.cancelled;
  }

  Future<void> _handleClosePressed() async {
    MidtransResult result = MidtransResult.cancelled;
    try {
      final currentUrl = await _controller.currentUrl() ?? '';
      if (currentUrl.startsWith('parkeasy://topup/')) {
        result = _resultFromUrl(currentUrl);
      }
    } catch (_) {
      // Fallback tetap cancelled bila URL aktif gagal dibaca.
    }

    if (!mounted) return;
    Navigator.of(context).pop(result);
  }

  @override
  void initState() {
    super.initState();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(_background)
      // Enable DOM storage (wajib untuk Midtrans Snap)
      ..enableZoom(false)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            // Reset timer setiap kali halaman baru mulai load
            _loadingTimer?.cancel();
            if (mounted) setState(() => _isLoading = true);

            // Auto-hide loader setelah 8 detik (fallback)
            _loadingTimer = Timer(const Duration(seconds: 8), () {
              if (mounted) setState(() => _isLoading = false);
            });
          },
          onPageFinished: (url) {
            _loadingTimer?.cancel();
            if (mounted) setState(() => _isLoading = false);
          },
          onWebResourceError: (error) {
            _loadingTimer?.cancel();
            if (mounted) setState(() => _isLoading = false);
          },
          onNavigationRequest: (request) {
            final url = request.url;
            // Intercept Midtrans callback deep links
            if (url.startsWith('parkeasy://topup/')) {
              final result = _resultFromUrl(url);
              if (mounted) Navigator.of(context).pop(result);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..setUserAgent(
        // User agent mobile agar Midtrans Snap tampil dengan benar
        'Mozilla/5.0 (Linux; Android 12; Pixel 6) AppleWebKit/537.36 '
        '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
      )
      ..loadRequest(Uri.parse(widget.snapUrl));
  }

  @override
  void dispose() {
    _loadingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF161D2F),
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Pembayaran',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        leading: IconButton(
          icon: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Icon(
              Icons.close_rounded,
              color: Colors.white,
              size: 18,
            ),
          ),
          onPressed: _handleClosePressed,
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),

          // Loading overlay — hanya tampil saat _isLoading = true
          AnimatedOpacity(
            opacity: _isLoading ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 400),
            child: IgnorePointer(
              ignoring: !_isLoading,
              child: Container(
                color: _background,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 48,
                        height: 48,
                        child: CircularProgressIndicator(
                          color: _primary,
                          strokeWidth: 3,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Memuat halaman pembayaran...',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
