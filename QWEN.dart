import 'package:flutter/material.dart';

void main() {
  runApp(const FlappyBirdSimple());
}

class FlappyBirdSimple extends StatelessWidget {
  const FlappyBirdSimple({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Flappy Bird - Simples',
      debugShowCheckedModeBanner: false,
      home: GameScreen(),
    );
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  // Estado do pássaro
  double birdY = 0;
  double birdVelocity = 0;
  double gravity = 0.5;
  double jumpStrength = -8;

  // Canos
  double pipeWidth = 100;
  double pipeGap = 200;
  List<double> pipeX = [300, 600, 900];
  List<double> pipeHeight = [150, 200, 100];

  // Jogo
  bool gameHasStarted = false;
  bool gameOver = false;
  int score = 0;

  // Animação
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1),
      vsync: this,
    )..repeat();
    _controller.addListener(() {
      setState(() {
        if (gameHasStarted && !gameOver) {
          // Atualiza posição do pássaro
          birdVelocity += gravity;
          birdY += birdVelocity;

          // Move os canos
          for (int i = 0; i < pipeX.length; i++) {
            pipeX[i] -= 2;

            // Reposiciona o cano quando sai da tela
            if (pipeX[i] < -pipeWidth) {
              pipeX[i] = 800;
              pipeHeight[i] = 50 + (150 * Random().nextDouble());
              score++;
            }

            // Detecção de colisão
            if (pipeX[i] < 100 + pipeWidth && pipeX[i] + pipeWidth > 100) {
              if (birdY < -300 + pipeHeight[i] || birdY > -300 + pipeHeight[i] + pipeGap) {
                gameOver = true;
              }
            }
          }

          // Colisão com chão ou teto
          if (birdY > 2 || birdY < -2.8) {
            birdY = birdY > 2 ? 2 : -2.8;
            birdVelocity = 0;
            gameOver = true;
          }
        }
      });
    });
  }

  void jump() {
    if (!gameHasStarted) {
      gameHasStarted = true;
      birdY = 0;
      birdVelocity = 0;
      score = 0;
      gameOver = false;
    } else if (gameOver) {
      // Reiniciar jogo
      birdY = 0;
      birdVelocity = 0;
      pipeX = [300, 600, 900];
      pipeHeight = [150, 200, 100];
      score = 0;
      gameOver = false;
      gameHasStarted = true;
    } else {
      birdVelocity = jumpStrength;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: jump,
      child: Scaffold(
        backgroundColor: const Color(0xFF4EC0CA), // Céu azul claro
        body: Stack(
          children: [
            // Chão
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                height: 20,
                color: const Color(0xFFDED895), // Chão amarelo-claro
              ),
            ),

            // Pássaro (círculo)
            AnimatedPositioned(
              duration: const Duration(milliseconds: 0),
              left: 100,
              top: birdY * 100 + 200, // Escala para melhor visualização
              child: Container(
                width: 50,
                height: 50,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.yellow,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.orange,
                      blurRadius: 10,
                      spreadRadius: 2,
                    )
                  ],
                ),
                child: const Center(
                  child: CircleAvatar(
                    backgroundColor: Colors.white,
                    radius: 8,
                    child: CircleAvatar(
                      backgroundColor: Colors.black,
                      radius: 3,
                    ),
                  ),
                ),
              ),
            ),

            // Canos
            ...List.generate(pipeX.length, (index) {
              return Positioned(
                left: pipeX[index],
                child: Column(
                  children: [
                    // Cano superior
                    Container(
                      width: pipeWidth,
                      height: pipeHeight[index],
                      color: const Color(0xFF2DBD45), // Verde cano
                    ),
                    SizedBox(height: pipeGap),
                    // Cano inferior
                    Container(
                      width: pipeWidth,
                      height: 500 - pipeHeight[index],
                      color: const Color(0xFF2DBD45),
                    ),
                  ],
                ),
              );
            }),

            // Placar
            Align(
              alignment: const Alignment(0, -0.8),
              child: Text(
                score.toString(),
                style: const TextStyle(
                  fontSize: 60,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  shadows: [
                    Shadow(color: Colors.black, offset: Offset(2, 2), blurRadius: 4)
                  ],
                ),
              ),
            ),

            // Tela de início
            if (!gameHasStarted)
              const Center(
                child: Text(
                  "TAP TO START",
                  style: TextStyle(
                    fontSize: 40,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    shadows: [
                      Shadow(color: Colors.black, blurRadius: 10)
                    ],
                  ),
                ),
              ),

            // Tela de Game Over
            if (gameOver && gameHasStarted)
              const Center(
                child: Text(
                  "GAME OVER\nTAP TO RESTART",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 40,
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    shadows: [
                      Shadow(color: Colors.black, blurRadius: 10)
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}