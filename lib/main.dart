import 'package:flutter/material.dart';
import 'features/racing/screens/race_screen_3d.dart';

/// RACER - 3D Aircraft Racing Game
/// Port 8118 - Web application

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RacerApp());
}

class RacerApp extends StatelessWidget {
  const RacerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RACER',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.dark(
          primary: Colors.amber,
          secondary: Colors.cyan,
          surface: Colors.grey.shade900,
        ),
        fontFamily: 'Roboto',
      ),
      home: const MainMenu(),
    );
  }
}

/// Main menu screen
class MainMenu extends StatelessWidget {
  const MainMenu({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1a1a2e),
              Color(0xFF16213e),
              Color(0xFF0f3460),
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Title
              const Text(
                'RACER',
                style: TextStyle(
                  fontSize: 80,
                  fontWeight: FontWeight.bold,
                  color: Colors.amber,
                  letterSpacing: 20,
                  shadows: [
                    Shadow(
                      color: Colors.amber,
                      blurRadius: 20,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                '3D AIRCRAFT RACING',
                style: TextStyle(
                  fontSize: 18,
                  color: Colors.cyan,
                  letterSpacing: 10,
                ),
              ),

              const SizedBox(height: 80),

              // Menu buttons
              _MenuButton(
                label: 'QUICK RACE',
                icon: Icons.flight,
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const RaceScreen3D(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
              _MenuButton(
                label: 'CAREER',
                icon: Icons.emoji_events,
                onPressed: () {
                  _showComingSoon(context, 'Career Mode');
                },
              ),
              const SizedBox(height: 20),
              _MenuButton(
                label: 'GARAGE',
                icon: Icons.garage,
                onPressed: () {
                  _showComingSoon(context, 'Garage');
                },
              ),
              const SizedBox(height: 20),
              _MenuButton(
                label: 'MULTIPLAYER',
                icon: Icons.people,
                onPressed: () {
                  _showComingSoon(context, 'Multiplayer');
                },
              ),
              const SizedBox(height: 20),
              _MenuButton(
                label: 'SETTINGS',
                icon: Icons.settings,
                onPressed: () {
                  _showComingSoon(context, 'Settings');
                },
              ),

              const SizedBox(height: 60),

              // Version info
              const Text(
                'v0.2.0 - 3D Aircraft Racing',
                style: TextStyle(
                  color: Colors.white30,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showComingSoon(BuildContext context, String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature - Coming Soon!'),
        backgroundColor: Colors.amber.shade700,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class _MenuButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  const _MenuButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  @override
  State<_MenuButton> createState() => _MenuButtonState();
}

class _MenuButtonState extends State<_MenuButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        transform: Matrix4.identity()
          ..setEntry(0, 0, _isHovered ? 1.05 : 1.0)
          ..setEntry(1, 1, _isHovered ? 1.05 : 1.0),
        child: ElevatedButton(
          onPressed: widget.onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: _isHovered
                ? Colors.amber.shade700
                : Colors.white.withValues(alpha: 0.1),
            foregroundColor: _isHovered ? Colors.black : Colors.white,
            padding: const EdgeInsets.symmetric(
              horizontal: 40,
              vertical: 20,
            ),
            minimumSize: const Size(280, 60),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: _isHovered ? Colors.amber : Colors.white30,
                width: 2,
              ),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 28),
              const SizedBox(width: 16),
              Text(
                widget.label,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
