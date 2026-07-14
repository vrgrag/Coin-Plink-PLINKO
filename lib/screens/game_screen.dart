import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum HiddenItem { coin, star, bomb }

extension _HiddenItemAsset on HiddenItem {
  String get asset {
    switch (this) {
      case HiddenItem.coin:
        return 'assets/Gold_Coin.webp';
      case HiddenItem.star:
        return 'assets/Star.webp';
      case HiddenItem.bomb:
        return 'assets/Bomb.webp';
    }
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with TickerProviderStateMixin {
  static const int _ballsCount = 3;

  final Random _rng = Random();

  List<HiddenItem> _hidden = <HiddenItem>[];
  List<bool> _revealed = <bool>[];
  int _score = 0;
  int _best = 0;
  int _round = 0;
  bool _acceptingInput = false;
  bool _gameOver = false;
  String _statusMessage = 'Find the golden coin!';
  int? _lastCoinIndex;

  @override
  void initState() {
    super.initState();
    SystemChrome.setPreferredOrientations(<DeviceOrientation>[
      DeviceOrientation.portraitUp,
    ]);
    _startNewRound(resetScore: true);
  }

  void _startNewRound({bool resetScore = false}) {
    final List<HiddenItem> items = <HiddenItem>[
      HiddenItem.coin,
      HiddenItem.star,
      HiddenItem.bomb,
    ];

    // Difficulty growth: after several successful rounds, prevent the coin
    // from staying in the same slot for too long, making it less predictable.
    do {
      items.shuffle(_rng);
    } while (_round >= 3 &&
        _lastCoinIndex != null &&
        items.indexOf(HiddenItem.coin) == _lastCoinIndex);

    setState(() {
      _hidden = items;
      _revealed = List<bool>.filled(_ballsCount, false);
      _round += 1;
      if (resetScore) {
        _round = 1;
        _score = 0;
        _gameOver = false;
      }
      _acceptingInput = true;
      _statusMessage = 'Round $_round · Tap a ball';
    });
  }

  Future<void> _onBallTapped(int index) async {
    if (!_acceptingInput || _revealed[index]) return;

    setState(() {
      _acceptingInput = false;
      _revealed[index] = true;
    });

    final HiddenItem item = _hidden[index];

    switch (item) {
      case HiddenItem.coin:
        _score += 10;
        _lastCoinIndex = index;
        setState(() {
          _statusMessage = 'You found the coin! +10';
        });
        break;
      case HiddenItem.star:
        _score += 25;
        _lastCoinIndex = _hidden.indexOf(HiddenItem.coin);
        setState(() {
          _statusMessage = 'Lucky star! +25 bonus';
        });
        break;
      case HiddenItem.bomb:
        setState(() {
          _statusMessage = 'Boom! Game over';
          _gameOver = true;
        });
        if (_score > _best) _best = _score;
        return;
    }

    await Future<void>.delayed(const Duration(milliseconds: 950));
    if (!mounted) return;
    _startNewRound();
  }

  void _restart() {
    setState(() {
      _round = 0;
      _lastCoinIndex = null;
    });
    _startNewRound(resetScore: true);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Image.asset(
              'assets/Background.webp',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  Container(color: const Color(0xFF0B1D3A)),
            ),
            Container(color: Colors.black.withValues(alpha: 0.10)),
            SafeArea(
              child: Column(
                children: <Widget>[
                  _TopBar(
                    score: _score,
                    best: _best,
                    onBack: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder:
                          (BuildContext context, BoxConstraints constraints) {
                        final double maxBallSize = min(
                              constraints.maxWidth / 3.6,
                              constraints.maxHeight / 3.0,
                            ).clamp(80.0, 180.0);

                        return Column(
                          children: <Widget>[
                            const SizedBox(height: 16),
                            _StatusBanner(
                              text: _statusMessage,
                              highlight: _gameOver,
                            ),
                            Expanded(
                              child: Center(
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: List<Widget>.generate(_ballsCount,
                                      (int i) {
                                    return _BallSlot(
                                      size: maxBallSize,
                                      revealed: _revealed[i],
                                      hiddenAsset: _hidden[i].asset,
                                      onTap: () => _onBallTapped(i),
                                    );
                                  }),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24.0,
                                vertical: 20.0,
                              ),
                              child: SizedBox(
                                height: 54,
                                child: _gameOver
                                    ? _ActionButton(
                                        label: 'PLAY AGAIN',
                                        onTap: _restart,
                                      )
                                    : Center(
                                        child: Text(
                                          'One tap · One reveal',
                                          style: TextStyle(
                                            color: Colors.white
                                                .withValues(alpha: 0.85),
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                            letterSpacing: 1.1,
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final int score;
  final int best;
  final VoidCallback onBack;

  const _TopBar({
    required this.score,
    required this.best,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: <Widget>[
          _CircleIconButton(icon: Icons.arrow_back_rounded, onTap: onBack),
          const Spacer(),
          _ScoreChip(label: 'SCORE', value: score),
          const SizedBox(width: 10),
          _ScoreChip(label: 'BEST', value: best),
        ],
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.35),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 1.5),
          ),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}

class _ScoreChip extends StatelessWidget {
  final String label;
  final int value;

  const _ScoreChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            label,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '$value',
            style: const TextStyle(
              color: Color(0xFFFFC738),
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final String text;
  final bool highlight;

  const _StatusBanner({required this.text, required this.highlight});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      decoration: BoxDecoration(
        color: highlight
            ? const Color(0xFFB0000C).withValues(alpha: 0.85)
            : Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.75), width: 1.5),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
        ),
      ),
    );
  }
}

class _BallSlot extends StatelessWidget {
  final double size;
  final bool revealed;
  final String hiddenAsset;
  final VoidCallback onTap;

  const _BallSlot({
    required this.size,
    required this.revealed,
    required this.hiddenAsset,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        transitionBuilder: (Widget child, Animation<double> anim) =>
            ScaleTransition(scale: anim, child: child),
        child: SizedBox(
          key: ValueKey<bool>(revealed),
          width: size,
          height: size,
          child: Image.asset(
            revealed ? hiddenAsset : 'assets/Ball.webp',
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Container(
              decoration: const BoxDecoration(
                color: Colors.white24,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _ActionButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: <Color>[
                Color(0xFFFFE178),
                Color(0xFFFFB300),
                Color(0xFFFF8A00),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 2),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Text(
              label,
              style: const TextStyle(
                color: Color(0xFF3A1E00),
                fontWeight: FontWeight.w800,
                fontSize: 18,
                letterSpacing: 1.6,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
