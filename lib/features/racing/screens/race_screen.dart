import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../game_engine.dart';
import '../widgets/racing_hud.dart';
import '../../../rendering/game_renderer.dart';

/// Main race screen with game rendering and HUD overlay
class RaceScreen extends StatefulWidget {
  const RaceScreen({super.key});

  @override
  State<RaceScreen> createState() => _RaceScreenState();
}

class _RaceScreenState extends State<RaceScreen> {
  late GameEngine _engine;
  bool _isInitialized = false;
  String? _errorMessage;

  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _initializeGame();
  }

  Future<void> _initializeGame() async {
    try {
      _engine = GameEngine();

      await _engine.initialize();

      // Listen for race finish
      _engine.onRaceFinished = () {
        // Could show results dialog, play sound, etc.
      };

      // Listen for state updates to rebuild
      _engine.addListener(_onEngineUpdate);

      setState(() {
        _isInitialized = true;
      });

      // Start the game loop
      _engine.start();

      // Auto-start race after a short delay
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          _engine.startRace();
        }
      });

      // Request focus for keyboard input
      _focusNode.requestFocus();
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to initialize game: $e';
      });
    }
  }

  void _onEngineUpdate() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _engine.removeListener(_onEngineUpdate);
    _engine.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is KeyDownEvent) {
      _engine.onKeyDown(event);
    } else if (event is KeyUpEvent) {
      _engine.onKeyUp(event);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_errorMessage != null) {
      return _buildErrorScreen();
    }

    if (!_isInitialized) {
      return _buildLoadingScreen();
    }

    return KeyboardListener(
      focusNode: _focusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Stack(
        children: [
          // Game canvas
          Positioned.fill(
            child: CustomPaint(
              painter: GameRenderer(
                state: _engine.state,
                screenSize: MediaQuery.of(context).size,
              ),
              size: Size.infinite,
            ),
          ),

          // HUD overlay
          Positioned.fill(
            child: RacingHUD(
              state: _engine.state,
              onPause: () => _engine.state.pauseRace(),
              onResume: () => _engine.state.resumeRace(),
            ),
          ),

          // Controls help (bottom right)
          Positioned(
            right: 20,
            bottom: 100,
            child: _buildControlsHelp(),
          ),

          // Back button (top left, for returning to menu)
          Positioned(
            left: 20,
            top: 60,
            child: _buildBackButton(),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingScreen() {
    return Container(
      color: const Color(0xFF1a1a2e),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              color: Colors.amber,
            ),
            SizedBox(height: 20),
            Text(
              'LOADING RACE...',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorScreen() {
    return Container(
      color: const Color(0xFF1a1a2e),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline,
              color: Colors.red,
              size: 64,
            ),
            const SizedBox(height: 20),
            Text(
              _errorMessage!,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _errorMessage = null;
                  _isInitialized = false;
                });
                _initializeGame();
              },
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlsHelp() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'CONTROLS',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          _ControlRow(keyLabel: 'W / Up', action: 'Accelerate'),
          _ControlRow(keyLabel: 'S / Down', action: 'Brake'),
          _ControlRow(keyLabel: 'A/D', action: 'Steer'),
          _ControlRow(keyLabel: 'Space', action: 'Nitro'),
          _ControlRow(keyLabel: 'ESC', action: 'Pause'),
        ],
      ),
    );
  }

  Widget _buildBackButton() {
    return IconButton(
      onPressed: () {
        _engine.stop();
        Navigator.of(context).pop();
      },
      icon: const Icon(Icons.arrow_back),
      color: Colors.white70,
      tooltip: 'Back to Menu',
    );
  }
}

class _ControlRow extends StatelessWidget {
  final String keyLabel;
  final String action;

  const _ControlRow({required this.keyLabel, required this.action});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              keyLabel,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontFamily: 'monospace',
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            action,
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
