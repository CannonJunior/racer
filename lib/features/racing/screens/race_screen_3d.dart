import 'dart:html' as html;
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../game_engine_3d.dart';
import '../widgets/racing_hud_3d.dart';

/// 3D Race screen with WebGL rendering
class RaceScreen3D extends StatefulWidget {
  const RaceScreen3D({super.key});

  @override
  State<RaceScreen3D> createState() => _RaceScreen3DState();
}

class _RaceScreen3DState extends State<RaceScreen3D> {
  late GameEngine3D _engine;
  bool _isInitialized = false;
  String? _errorMessage;

  final FocusNode _focusNode = FocusNode();
  static const String _viewType = 'webgl-canvas';
  late html.CanvasElement _canvas;

  @override
  void initState() {
    super.initState();
    _registerWebGLView();
    _initializeGame();
  }

  /// Register the WebGL canvas as a platform view
  void _registerWebGLView() {
    // Create canvas element
    _canvas = html.CanvasElement()
      ..width = 1280
      ..height = 720
      ..style.width = '100%'
      ..style.height = '100%';

    // Register the view factory
    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => _canvas,
    );
  }

  Future<void> _initializeGame() async {
    try {
      _engine = GameEngine3D();

      // Wait for canvas to be ready
      await Future.delayed(const Duration(milliseconds: 100));

      await _engine.initialize(_canvas);

      _engine.onRaceFinished = () {
        // Handle race finish
      };

      _engine.addListener(_onEngineUpdate);

      setState(() {
        _isInitialized = true;
      });

      _engine.start();

      // Auto-start race after countdown
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          _engine.startRace();
        }
      });

      _focusNode.requestFocus();
    } catch (e, stackTrace) {
      print('Error initializing game: $e');
      print(stackTrace);
      setState(() {
        _errorMessage = 'Failed to initialize 3D game: $e';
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
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Update canvas size
          final width = constraints.maxWidth.toInt();
          final height = constraints.maxHeight.toInt();
          if (_canvas.width != width || _canvas.height != height) {
            _engine.resize(width, height);
          }

          return Stack(
            children: [
              // WebGL Canvas
              Positioned.fill(
                child: HtmlElementView(
                  viewType: _viewType,
                ),
              ),

              // HUD overlay
              Positioned.fill(
                child: RacingHUD3D(
                  state: _engine.state,
                  cameraMode: _engine.cameraModeString,
                  onPause: () => _engine.state.pauseRace(),
                  onResume: () => _engine.state.resumeRace(),
                ),
              ),

              // Controls help
              Positioned(
                right: 20,
                bottom: 100,
                child: _buildControlsHelp(),
              ),

              // Back button
              Positioned(
                left: 20,
                top: 60,
                child: _buildBackButton(),
              ),
            ],
          );
        },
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
              'INITIALIZING 3D ENGINE...',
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
        color: Colors.black.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'FLIGHT CONTROLS',
            style: TextStyle(
              color: Colors.amber,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: 8),
          _ControlRow(keyLabel: 'W', action: 'Thrust'),
          _ControlRow(keyLabel: 'S', action: 'Reduce Thrust'),
          _ControlRow(keyLabel: 'A/D', action: 'Roll & Turn'),
          _ControlRow(keyLabel: 'Q/E', action: 'Pitch Up/Down'),
          _ControlRow(keyLabel: 'Space', action: 'Afterburner'),
          _ControlRow(keyLabel: 'C', action: 'Camera Mode'),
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
