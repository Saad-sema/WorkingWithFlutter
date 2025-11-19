import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

void main() => runApp(CarDodgeGame());

class CarDodgeGame extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Car Dodge Game',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: GameScreen(),
    );
  }
}

class GameScreen extends StatefulWidget {
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  double playerX = 0;
  List<Map<String, double>> obstacles = [];
  double obstacleSpeed = 0.005;
  int score = 0;
  bool isGameOver = false;

  Timer gameTimer = Timer(Duration.zero, () {});
  Timer? spawnTimer;
  Random random = Random();

  // ✅ True car ratio scaled down slightly
  final double playerCarWidth = 57;  // (95 * 0.6)
  final double playerCarHeight = 134; // (223 * 0.6)
  final double enemyCarWidth = 63;   // (105 * 0.6)
  final double enemyCarHeight = 114; // (190 * 0.6)

  @override
  void initState() {
    super.initState();
    resetGame();
  }

  void resetGame() {
    if (gameTimer.isActive) gameTimer.cancel();
    spawnTimer?.cancel();

    playerX = 0;
    obstacles.clear();
    score = 0;
    isGameOver = false;

    gameTimer = Timer.periodic(Duration(milliseconds: 16), (_) => updateGame());

    spawnTimer = Timer.periodic(Duration(milliseconds: random.nextInt(800) + 700), (_) {
      if (isGameOver) return;

      if (obstacles.length < 3) {
        double xPos = 0.1 + random.nextDouble() * 0.8;
        obstacles.add({'x': xPos, 'y': 0});
      }

      spawnTimer?.cancel();
      spawnTimer = Timer.periodic(Duration(milliseconds: random.nextInt(800) + 700), (_) {
        if (isGameOver) return;
        if (obstacles.length < 3) {
          double xPos = 0.1 + random.nextDouble() * 0.8;
          obstacles.add({'x': xPos, 'y': 0});
        }
      });
    });
  }

  void updateGame() {
    setState(() {
      obstacleSpeed = 0.006 + score * 0.0001;

      for (var obs in obstacles) {
        obs['y'] = obs['y']! + obstacleSpeed;
      }

      obstacles.removeWhere((obs) {
        if (obs['y']! > 1.0) {
          score++;
          return true;
        }
        return false;
      });

      checkCollision();
    });
  }

  void checkCollision() {
    final screen = MediaQuery.of(context).size;

    final playerRect = Rect.fromLTWH(
      screen.width * (playerX + 1) / 2 - playerCarWidth / 2,
      screen.height - playerCarHeight - 30,
      playerCarWidth,
      playerCarHeight,
    );

    for (var obs in obstacles) {
      final obstacleRect = Rect.fromLTWH(
        screen.width * obs['x']! - enemyCarWidth / 2,
        screen.height * obs['y']!,
        enemyCarWidth,
        enemyCarHeight,
      );

      // ✅ Accurate collision (visual touch)
      if (playerRect.overlaps(obstacleRect)) {
        // add a small tolerance so slight visual gap doesn’t trigger
        double dx = (playerRect.center.dx - obstacleRect.center.dx).abs();
        double dy = (playerRect.center.dy - obstacleRect.center.dy).abs();

        if (dx < (playerCarWidth / 2 + enemyCarWidth / 2) * 0.9 &&
            dy < (playerCarHeight / 2 + enemyCarHeight / 2) * 0.95) {
          if (gameTimer.isActive) gameTimer.cancel();
          spawnTimer?.cancel();
          isGameOver = true;
          break;
        }
      }
    }
  }

  @override
  void dispose() {
    if (gameTimer.isActive) gameTimer.cancel();
    spawnTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: Colors.grey[900],
      body: GestureDetector(
        onHorizontalDragUpdate: (details) {
          if (isGameOver) return;
          setState(() {
            playerX += details.delta.dx / MediaQuery.of(context).size.width * 2;
            playerX = playerX.clamp(-1.0, 1.0);
          });
        },
        child: Stack(
          children: [
            AnimatedBackground(),

            // Player Car
            Positioned(
              bottom: 30,
              left: screen.width * (playerX + 1) / 2 - playerCarWidth / 2,
              child: Image.asset(
                'assets/player_car.png',
                width: playerCarWidth,
                height: playerCarHeight,
                fit: BoxFit.contain,
              ),
            ),

            // Enemy Cars
            for (var obs in obstacles)
              Positioned(
                top: screen.height * obs['y']!,
                left: screen.width * obs['x']! - enemyCarWidth / 2,
                child: Image.asset(
                  'assets/enemy_car.png',
                  width: enemyCarWidth,
                  height: enemyCarHeight,
                  fit: BoxFit.contain,
                ),
              ),

            // Score Display
            Positioned(
              top: 50,
              left: screen.width / 2 - 70,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '🏁 Score: $score',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.yellowAccent,
                  ),
                ),
              ),
            ),

            // Game Over
            if (isGameOver)
              Center(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  padding: EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.car_crash, size: 64, color: Colors.redAccent),
                      SizedBox(height: 10),
                      Text(
                        'Game Over!',
                        style: TextStyle(
                            color: Colors.redAccent,
                            fontSize: 36,
                            fontWeight: FontWeight.bold),
                      ),
                      SizedBox(height: 20),
                      Text(
                        'Your Score: $score',
                        style: TextStyle(
                            color: Colors.white70,
                            fontSize: 22,
                            fontWeight: FontWeight.w600),
                      ),
                      SizedBox(height: 30),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.greenAccent[400],
                          padding: EdgeInsets.symmetric(
                              horizontal: 32, vertical: 12),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: resetGame,
                        icon: Icon(Icons.replay, color: Colors.black),
                        label: Text(
                          'Restart',
                          style: TextStyle(
                              color: Colors.black,
                              fontSize: 20,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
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

/// Moving road background
class AnimatedBackground extends StatefulWidget {
  @override
  _AnimatedBackgroundState createState() => _AnimatedBackgroundState();
}

class _AnimatedBackgroundState extends State<AnimatedBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController controller;

  @override
  void initState() {
    super.initState();
    controller = AnimationController(vsync: this, duration: Duration(seconds: 2))
      ..repeat();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) {
        return CustomPaint(
          size: Size.infinite,
          painter: RoadPainter(controller.value),
        );
      },
    );
  }
}

class RoadPainter extends CustomPainter {
  final double offset;
  RoadPainter(this.offset);

  @override
  void paint(Canvas canvas, Size size) {
    final roadPaint = Paint()..color = Colors.grey[800]!;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), roadPaint);

    final linePaint = Paint()
      ..color = Colors.white70
      ..strokeWidth = 6;

    for (double i = 0; i < size.height; i += 60) {
      double y = (i + offset * 60) % size.height;
      canvas.drawLine(Offset(size.width / 2, y),
          Offset(size.width / 2, y + 30), linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant RoadPainter oldDelegate) => true;
}
