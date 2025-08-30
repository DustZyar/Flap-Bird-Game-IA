import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

void main() {
  runApp(const FlappyCloneApp());
}

/// ---------------------------------------------------------------
/// FLAPPY-STYLE GAME IN PURE FLUTTER (single file)
/// ---------------------------------------------------------------
/// How to run:
/// 1) flutter create flappy_clone
/// 2) Replace lib/main.dart with this file's contents
/// 3) flutter run
/// No assets or extra packages required.
/// ---------------------------------------------------------------

class FlappyCloneApp extends StatelessWidget {
  const FlappyCloneApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Flappy Clone',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0f1226),
      ),
      home: const GamePage(),
    );
  }
}

enum GamePhase { ready, running, paused, gameOver }

class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> with WidgetsBindingObserver {
  // Physics
  double gravity = 1900.0; // px/s^2
  double flapImpulse = -600.0; // px/s upward impulse
  double birdRadius = 18.0; // px
  double groundHeight = 100.0; // px
  double pipeWidth = 80.0; // px
  double pipeGap = 170.0; // px (distance between top and bottom pipes)
  double scrollSpeed = 200.0; // px/s

  // World state
  double birdY = 0; // center y in px
  double birdVY = 0; // velocity y in px/s
  late double screenW;
  late double screenH;

  GamePhase phase = GamePhase.ready;

  // Pipes
  final int pipeCount = 3; // recycle 3 pipes
  final List<_Pipe> pipes = [];
  final Random rng = Random();

  // Loop
  Timer? _timer;
  DateTime? _lastTick;

  // Score
  int score = 0;
  int best = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      if (phase == GamePhase.running) {
        _pause();
      }
    }
    super.didChangeAppLifecycleState(state);
  }

  void _startIfReady() {
    if (phase == GamePhase.ready) {
      _startGame();
    } else if (phase == GamePhase.gameOver) {
      _resetGame();
      _startGame();
    } else if (phase == GamePhase.paused) {
      _resume();
    } else {
      _flap();
    }
  }

  void _startGame() {
    setState(() {
      phase = GamePhase.running;
      _lastTick = DateTime.now();
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 16), (_) => _tick());
  }

  void _pause() {
    setState(() => phase = GamePhase.paused);
    _timer?.cancel();
    _timer = null;
  }

  void _resume() {
    setState(() {
      phase = GamePhase.running;
      _lastTick = DateTime.now();
    });
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 16), (_) => _tick());
  }

  void _gameOver() {
    setState(() {
      phase = GamePhase.gameOver;
      best = max(best, score);
    });
    _timer?.cancel();
    _timer = null;
  }

  void _resetGame() {
    setState(() {
      score = 0;
      birdVY = 0;
      // birdY will be set in layout builder using screenH
      pipes.clear();
      // generate initial pipes
      double startX = screenW + 100;
      for (int i = 0; i < pipeCount; i++) {
        final gapCenter = _randomGapCenter();
        pipes.add(_Pipe(x: startX + i * (screenW * 0.6), gapCenterY: gapCenter));
      }
      phase = GamePhase.ready;
    });
  }

  void _flap() {
    if (phase == GamePhase.running || phase == GamePhase.ready) {
      setState(() {
        birdVY = flapImpulse;
        if (phase == GamePhase.ready) {
          _startGame();
        }
      });
    }
  }

  void _tick() {
    if (_lastTick == null || phase != GamePhase.running) return;
    final now = DateTime.now();
    final dt = now.difference(_lastTick!).inMilliseconds / 1000.0;
    _lastTick = now;

    // Integrate bird
    birdVY += gravity * dt;
    birdY += birdVY * dt;

    // Move pipes
    for (final p in pipes) {
      p.x -= scrollSpeed * dt;
    }

    // Recycle & score
    for (final p in pipes) {
      if (!p.passed && p.x + pipeWidth < screenW * 0.35) {
        // Bird x ~ 35% of screen
        p.passed = true;
        score += 1;
      }
      if (p.x + pipeWidth < -20) {
        // recycle to the far right
        final maxX = pipes.map((e) => e.x).reduce(max);
        p
          ..x = maxX + screenW * 0.6
          ..gapCenterY = _randomGapCenter()
          ..passed = false;
      }
    }

    // Collisions
    final groundY = screenH - groundHeight;
    if (birdY + birdRadius >= groundY) {
      birdY = groundY - birdRadius;
      _gameOver();
      return;
    }
    if (birdY - birdRadius <= 0) {
      birdY = birdRadius;
      birdVY = 0;
    }

    // Bird X position (fixed)
    final birdX = screenW * 0.35;

    for (final p in pipes) {
      final inX = birdX + birdRadius > p.x && birdX - birdRadius < p.x + pipeWidth;
      if (!inX) continue;
      final topEnd = p.gapCenterY - pipeGap / 2;
      final botStart = p.gapCenterY + pipeGap / 2;
      final hitTop = birdY - birdRadius < topEnd;
      final hitBottom = birdY + birdRadius > botStart;
      if (hitTop || hitBottom) {
        _gameOver();
        return;
      }
    }

    setState(() {}); // repaint
  }

  double _randomGapCenter() {
    final topMargin = 40.0;
    final bottomMargin = groundHeight + 40.0;
    final minY = topMargin + pipeGap / 2;
    final maxY = screenH - bottomMargin - pipeGap / 2;
    return rng.nextDouble() * (maxY - minY) + minY;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        screenW = constraints.maxWidth;
        screenH = constraints.maxHeight;

        // Initialize positions when first building or after hot reload
        if (pipes.isEmpty) {
          _resetGame();
          birdY = screenH * 0.4; // initial bird height
        }

        return GestureDetector(
          onTap: _startIfReady,
          onPanDown: (_) => _startIfReady(),
          child: Stack(
            children: [
              // Game world
              CustomPaint(
                size: Size(screenW, screenH),
                painter: _WorldPainter(
                  birdX: screenW * 0.35,
                  birdY: birdY,
                  birdR: birdRadius,
                  pipes: pipes,
                  pipeW: pipeWidth,
                  gap: pipeGap,
                  groundHeight: groundHeight,
                  score: score,
                  phase: phase,
                ),
              ),

              // HUD overlay
              Positioned(
                top: MediaQuery.of(context).padding.top + 8,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const SizedBox(width: 8),
                    _Pill(text: 'Score: $score'),
                    _Pill(text: 'Best: $best'),
                    IconButton(
                      icon: Icon(phase == GamePhase.paused ? Icons.play_arrow : Icons.pause),
                      onPressed: () {
                        if (phase == GamePhase.running) {
                          _pause();
                        } else if (phase == GamePhase.paused) {
                          _resume();
                        }
                      },
                    ),
                  ],
                ),
              ),

              // Center prompts
              if (phase == GamePhase.ready) _CenterBanner(
                title: 'FLAPPY CLONE',
                subtitle: 'Toque para voar',
                actionText: 'COMEÇAR',
              ),
              if (phase == GamePhase.paused) _CenterBanner(
                title: 'PAUSADO',
                subtitle: 'Toque para continuar',
                actionText: 'CONTINUAR',
              ),
              if (phase == GamePhase.gameOver)
                _GameOverOverlay(
                  score: score,
                  best: best,
                  onRestart: () {
                    _resetGame();
                    _startGame();
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Pipe {
  _Pipe({required this.x, required this.gapCenterY});
  double x; // left x
  double gapCenterY; // center y of the hole
  bool passed = false; // for scoring
}

class _WorldPainter extends CustomPainter {
  _WorldPainter({
    required this.birdX,
    required this.birdY,
    required this.birdR,
    required this.pipes,
    required this.pipeW,
    required this.gap,
    required this.groundHeight,
    required this.score,
    required this.phase,
  });

  final double birdX;
  final double birdY;
  final double birdR;
  final List<_Pipe> pipes;
  final double pipeW;
  final double gap;
  final double groundHeight;
  final int score;
  final GamePhase phase;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Background gradient sky
    final sky = Rect.fromLTWH(0, 0, w, h);
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF0f1226), Color(0xFF1b2a4b)],
      ).createShader(sky);
    canvas.drawRect(sky, skyPaint);

    // Subtle stars
    final starPaint = Paint()..color = const Color(0x22FFFFFF);
    for (int i = 0; i < 40; i++) {
      final dx = (i * 73) % w;
      final dy = (i * 131) % (h - groundHeight - 40);
      canvas.drawCircle(Offset(dx.toDouble(), dy.toDouble() + 20), 1.0, starPaint);
    }

    // Pipes
    final pipePaint = Paint()..color = const Color(0xFF66e38d);
    final capPaint = Paint()..color = const Color(0xFF36b86b);

    for (final p in pipes) {
      final topBottom = p.gapCenterY - gap / 2;
      final bottomTop = p.gapCenterY + gap / 2;

      // Top pipe
      final topRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(p.x, 0, pipeW, max(0, topBottom)),
        const Radius.circular(6),
      );
      canvas.drawRRect(topRect, pipePaint);
      canvas.drawRect(Rect.fromLTWH(p.x - 2, topBottom - 18, pipeW + 4, 18), capPaint);

      // Bottom pipe
      final bottomRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(p.x, bottomTop, pipeW, h - groundHeight - bottomTop),
        const Radius.circular(6),
      );
      canvas.drawRRect(bottomRect, pipePaint);
      canvas.drawRect(Rect.fromLTWH(p.x - 2, bottomTop, pipeW + 4, 18), capPaint);
    }

    // Ground
    final groundY = h - groundHeight;
    final groundRect = Rect.fromLTWH(0, groundY, w, groundHeight);
    final groundPaint = Paint()..color = const Color(0xFF2a2538);
    canvas.drawRect(groundRect, groundPaint);

    // Ground stripes for parallax
    final stripePaint = Paint()..color = const Color(0x3322ff99);
    for (int i = 0; i < w; i += 26) {
      canvas.drawRect(Rect.fromLTWH(i.toDouble(), groundY + 18, 14, 6), stripePaint);
    }

    // Bird (simple circle with beak and eye)
    final birdCenter = Offset(birdX, birdY);
    final birdBody = Paint()..color = const Color(0xFFffd166);
    final birdWing = Paint()..color = const Color(0xFFe09f3e);
    final birdBeak = Paint()..color = const Color(0xFFf3722c);
    final birdEye = Paint()..color = Colors.black;

    canvas.drawCircle(birdCenter, birdR, birdBody);
    canvas.drawCircle(birdCenter.translate(0, 4), birdR * 0.7, birdWing);
    final beak = Path()
      ..moveTo(birdCenter.dx + birdR, birdCenter.dy)
      ..lineTo(birdCenter.dx + birdR + 10, birdCenter.dy - 4)
      ..lineTo(birdCenter.dx + birdR + 10, birdCenter.dy + 4)
      ..close();
    canvas.drawPath(beak, birdBeak);
    canvas.drawCircle(birdCenter.translate(6, -4), 2.2, birdEye);

    // Score text
    final tp = TextPainter(
      text: TextSpan(
        text: '$score',
        style: const TextStyle(
          fontSize: 52,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          shadows: [Shadow(blurRadius: 8, color: Colors.black54, offset: Offset(0, 2))],
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout();

    if (phase == GamePhase.running) {
      tp.paint(canvas, Offset(w / 2 - tp.width / 2, 30));
    }
  }

  @override
  bool shouldRepaint(covariant _WorldPainter old) {
    return birdY != old.birdY ||
        pipes != old.pipes ||
        score != old.score ||
        phase != old.phase;
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0x66222a44),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x3322ff99)),
      ),
      child: Text(
        text,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _CenterBanner extends StatelessWidget {
  const _CenterBanner({required this.title, required this.subtitle, required this.actionText});
  final String title;
  final String subtitle;
  final String actionText;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w900,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 16, color: Colors.white70),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF22c55e),
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [
                BoxShadow(blurRadius: 20, color: Colors.black38, offset: Offset(0, 8)),
              ],
            ),
            child: Text(
              actionText,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: Colors.black),
            ),
          )
        ],
      ),
    );
  }
}

class _GameOverOverlay extends StatelessWidget {
  const _GameOverOverlay({required this.score, required this.best, required this.onRestart});
  final int score;
  final int best;
  final VoidCallback onRestart;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(20),
        margin: const EdgeInsets.symmetric(horizontal: 28),
        decoration: BoxDecoration(
          color: const Color(0xDD141729),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0x3322ff99)),
          boxShadow: const [BoxShadow(blurRadius: 24, color: Colors.black45, offset: Offset(0, 10))],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'GAME OVER',
              style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            Text('Pontuação: $score', style: const TextStyle(fontSize: 18)),
            Text('Recorde: $best', style: const TextStyle(fontSize: 16, color: Colors.white70)),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: onRestart,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF22c55e),
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('JOGAR DE NOVO', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0x6622ff99)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('SAIR'),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}
