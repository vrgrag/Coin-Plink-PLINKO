import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'main_menu_screen.dart';

/// Splash screen that tracks the real progress of asset loading.
/// Supports both portrait and landscape orientations.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  static const List<String> _gameAssets = <String>[
    'assets/Background.webp',
    'assets/Ball.webp',
    'assets/Bomb.webp',
    'assets/Game_Name.webp',
    'assets/Gold_Coin.webp',
    'assets/Star.webp',
    'assets/Vertical_Loading.webp',
    'assets/Horizontal_Loading.webp',
  ];

  // Reserve part of the progress for the first frame render of the
  // main menu, so the bar never fills up before the app is truly ready.
  static const double _assetsWeight = 0.85;
  static const double _finalizeWeight = 0.15;

  double _progress = 0.0;
  int _dotsCount = 1;
  Timer? _dotsTimer;
  bool _didStartLoading = false;

  @override
  void initState() {
    super.initState();
    _dotsTimer = Timer.periodic(const Duration(milliseconds: 450), (_) {
      if (!mounted) return;
      setState(() {
        _dotsCount = (_dotsCount % 3) + 1;
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didStartLoading) {
      _didStartLoading = true;
      _startLoading();
    }
  }

  Future<void> _startLoading() async {
    final int totalSteps = _gameAssets.length;
    int loadedSteps = 0;

    for (final String assetPath in _gameAssets) {
      try {
        if (mounted) {
          await precacheImage(AssetImage(assetPath), context);
        } else {
          await rootBundle.load(assetPath);
        }
      } catch (e) {
        debugPrint('Failed to preload $assetPath: $e');
      }
      loadedSteps++;
      if (!mounted) return;
      setState(() {
        _progress = (loadedSteps / totalSteps) * _assetsWeight;
      });
    }

    // Wait for the engine to schedule at least one more frame so the
    // main menu can safely render its images from cache.
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;
    setState(() {
      _progress = _assetsWeight + _finalizeWeight * 0.5;
    });

    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    setState(() {
      _progress = 1.0;
    });

    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;

    await Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (_, __, ___) => const MainMenuScreen(),
        transitionsBuilder: (_, Animation<double> anim, __, Widget child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _dotsTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1D3A),
      body: OrientationBuilder(
        builder: (BuildContext context, Orientation orientation) {
          final bool isPortrait = orientation == Orientation.portrait;
          final String bgAsset = isPortrait
              ? 'assets/Vertical_Loading.webp'
              : 'assets/Horizontal_Loading.webp';

          return Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Image.asset(
                bgAsset,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    Container(color: const Color(0xFF0B1D3A)),
              ),
              SafeArea(
                child: LayoutBuilder(
                  builder: (BuildContext ctx, BoxConstraints constraints) {
                    final double barWidth = isPortrait
                        ? constraints.maxWidth * 0.7
                        : constraints.maxWidth * 0.5;

                    return Align(
                      alignment: isPortrait
                          ? const Alignment(0, 0.75)
                          : const Alignment(0, 0.75),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: <Widget>[
                          _LoadingText(dotsCount: _dotsCount),
                          const SizedBox(height: 18),
                          _ProgressBar(
                            width: barWidth,
                            progress: _progress,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '${(_progress * 100).clamp(0, 100).toInt()}%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.2,
                              shadows: <Shadow>[
                                Shadow(
                                  color: Colors.black54,
                                  blurRadius: 4,
                                  offset: Offset(0, 1),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LoadingText extends StatelessWidget {
  final int dotsCount;
  const _LoadingText({required this.dotsCount});

  @override
  Widget build(BuildContext context) {
    final String dots = '.' * dotsCount;
    return Text(
      'Loading$dots',
      style: const TextStyle(
        color: Colors.white,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: 2.0,
        shadows: <Shadow>[
          Shadow(
            color: Colors.black87,
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final double width;
  final double progress;

  const _ProgressBar({required this.width, required this.progress});

  @override
  Widget build(BuildContext context) {
    const double height = 18.0;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(height / 2),
        border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 1.5),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(height / 2),
        child: Align(
          alignment: Alignment.centerLeft,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: progress.clamp(0.0, 1.0)),
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
            builder: (BuildContext context, double value, _) {
              return FractionallySizedBox(
                widthFactor: value,
                heightFactor: 1.0,
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: <Color>[
                        Color(0xFFFFE178),
                        Color(0xFFFFB300),
                        Color(0xFFFF8A00),
                      ],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
