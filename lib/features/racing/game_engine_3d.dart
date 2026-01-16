import 'dart:async';
import 'dart:html' as html;
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vector_math/vector_math.dart';
import '../../rendering3d/webgl_renderer.dart';
import '../../rendering3d/camera3d.dart';
import '../../rendering3d/mesh.dart';
import '../../rendering3d/math/transform3d.dart';
import '../../physics/flight_physics.dart';

/// Game state for 3D racing
class GameState3D {
  /// Player aircraft transform
  final Transform3d playerTransform = Transform3d(
    position: Vector3(0, 50, 0),
    rotation: Vector3(0, 0, 0),
  );

  /// Flight physics
  late FlightPhysics flightPhysics;

  /// Flight input state
  final FlightInput flightInput = FlightInput();

  /// Race timing
  double raceTime = 0;
  bool raceStarted = false;
  bool raceFinished = false;
  bool isPaused = false;

  /// Lap tracking
  int currentLap = 0;
  int totalLaps = 3;
  double bestLapTime = double.infinity;
  double currentLapTime = 0;

  /// Position in race
  int position = 1;
  int totalRacers = 6;

  GameState3D() {
    flightPhysics = FlightPhysics();
  }

  /// Current speed for HUD
  double get speed => flightPhysics.state.speed;

  /// Nitro percentage
  double get nitroPercent => flightPhysics.nitroPercent;

  /// Is nitro active
  bool get isNitroActive => flightPhysics.state.isNitroActive;

  /// Current altitude
  double get altitude => playerTransform.position.y;

  void pauseRace() {
    isPaused = true;
  }

  void resumeRace() {
    isPaused = false;
  }
}

/// GameEngine3D - Main game loop for 3D aircraft racing
///
/// Handles WebGL rendering, physics updates, and input processing.
class GameEngine3D extends ChangeNotifier {
  /// Canvas element for WebGL
  late html.CanvasElement _canvas;

  /// WebGL renderer
  late WebGLRenderer _renderer;

  /// Camera following aircraft
  late Camera3D _camera;

  /// Game state
  final GameState3D state = GameState3D();

  /// Aircraft mesh
  late Mesh _aircraftMesh;

  /// Ground/terrain mesh
  late Mesh _groundMesh;

  /// Cached ground transform (prevents allocation every frame)
  final Transform3d _groundTransform = Transform3d();

  /// Checkpoint meshes
  final List<Mesh> _checkpointMeshes = [];
  final List<Transform3d> _checkpointTransforms = [];

  /// Game loop timer
  Timer? _gameLoopTimer;
  DateTime _lastUpdateTime = DateTime.now();

  /// Is engine running
  bool _isRunning = false;

  /// Race finished callback
  VoidCallback? onRaceFinished;

  // GUARDRAIL: Throttle UI updates to prevent system crash
  // HUD only needs ~10fps, not 60fps
  DateTime _lastNotifyTime = DateTime.now();
  static const int _notifyIntervalMs = 100; // 10 updates per second max

  // GUARDRAIL: Frame budget tracking to prevent runaway rendering
  int _droppedFrames = 0;
  static const int _maxFrameTimeMs = 50; // Skip frames if taking >50ms
  static const int _maxDroppedFrames = 30; // Warn after 30 dropped frames

  /// Initialize the game engine
  Future<void> initialize(html.CanvasElement canvas) async {
    _canvas = canvas;

    // Create WebGL renderer
    _renderer = WebGLRenderer(_canvas);

    // Create camera
    _camera = Camera3D(
      position: Vector3(0, 60, 30),
      aspectRatio: _canvas.width! / _canvas.height!,
    );
    _camera.setMode(CameraMode.thirdPerson);

    // Create meshes
    _createMeshes();

    // Set up checkpoints
    _createCheckpoints();

    print('GameEngine3D initialized');
  }

  /// Create game meshes
  void _createMeshes() {
    // Create aircraft mesh
    _aircraftMesh = Mesh.aircraft(
      length: 4.0,
      primaryColor: Vector3(0.9, 0.2, 0.1), // Red
      secondaryColor: Vector3(0.2, 0.2, 0.25), // Dark gray
    );

    // GUARDRAIL: Reduced divisions from 50 to 20 to prevent GPU overload
    // 20x20 = 400 cells vs 50x50 = 2500 cells (6x reduction)
    _groundMesh = _createGridGround(2000, 20);
  }

  /// Create a grid-patterned ground
  Mesh _createGridGround(double size, int divisions) {
    final List<double> vertices = [];
    final List<int> indices = [];
    final List<double> colors = [];

    final cellSize = size / divisions;
    final halfSize = size / 2;

    int vertexIndex = 0;

    for (int x = 0; x < divisions; x++) {
      for (int z = 0; z < divisions; z++) {
        final xPos = x * cellSize - halfSize;
        final zPos = z * cellSize - halfSize;

        // Add 4 vertices for each cell
        vertices.addAll([
          xPos, 0, zPos,
          xPos + cellSize, 0, zPos,
          xPos + cellSize, 0, zPos + cellSize,
          xPos, 0, zPos + cellSize,
        ]);

        // Checkerboard color pattern
        final isLight = (x + z) % 2 == 0;
        final color = isLight
            ? [0.15, 0.15, 0.2, 1.0]
            : [0.1, 0.1, 0.15, 1.0];

        for (int i = 0; i < 4; i++) {
          colors.addAll(color);
        }

        // Add indices for two triangles
        indices.addAll([
          vertexIndex, vertexIndex + 1, vertexIndex + 2,
          vertexIndex, vertexIndex + 2, vertexIndex + 3,
        ]);

        vertexIndex += 4;
      }
    }

    return Mesh(
      vertices: Float32List.fromList(vertices.map((v) => v.toDouble()).toList()),
      indices: Uint16List.fromList(indices),
      colors: Float32List.fromList(colors.map((v) => v.toDouble()).toList()),
    );
  }

  /// Create race checkpoints
  void _createCheckpoints() {
    // Create a simple oval race course with checkpoints
    final numCheckpoints = 8;
    final courseRadius = 400.0;
    final courseHeight = 50.0;

    for (int i = 0; i < numCheckpoints; i++) {
      final checkpoint = Mesh.cube(
        size: 30.0,
        color: Vector3(0.2, 0.8, 0.3),
      );

      final transform = Transform3d(
        position: Vector3(
          courseRadius * 0.8 * (0.5 - (i / numCheckpoints)).abs() * 2 * (i < numCheckpoints / 2 ? 1 : -1),
          courseHeight,
          courseRadius * (i < numCheckpoints / 2
              ? (i / (numCheckpoints / 2) - 0.5) * 2
              : ((numCheckpoints - i) / (numCheckpoints / 2) - 0.5) * 2),
        ),
      );

      _checkpointMeshes.add(checkpoint);
      _checkpointTransforms.add(transform);
    }
  }

  /// Start the game loop
  void start() {
    if (_isRunning) return;
    _isRunning = true;
    _lastUpdateTime = DateTime.now();

    // 60 FPS game loop
    _gameLoopTimer = Timer.periodic(
      const Duration(milliseconds: 16),
      (_) => _gameLoop(),
    );

    print('GameEngine3D started');
  }

  /// Stop the game loop
  void stop() {
    _isRunning = false;
    _gameLoopTimer?.cancel();
    _gameLoopTimer = null;
    print('GameEngine3D stopped');
  }

  /// Start the race
  void startRace() {
    state.raceStarted = true;
    state.raceTime = 0;
    state.currentLap = 1;
    notifyListeners();
  }

  /// Main game loop
  void _gameLoop() {
    if (!_isRunning) return;

    final frameStartTime = DateTime.now();
    final dt = (frameStartTime.difference(_lastUpdateTime).inMicroseconds / 1000000.0)
        .clamp(0.001, 0.1);
    _lastUpdateTime = frameStartTime;

    // GUARDRAIL: Skip frame if we're taking too long (prevents system freeze)
    if (dt > _maxFrameTimeMs / 1000.0) {
      _droppedFrames++;
      if (_droppedFrames >= _maxDroppedFrames) {
        print('WARNING: Dropped $_droppedFrames frames - system under heavy load');
        _droppedFrames = 0;
      }
      // Still update time but skip heavy rendering
      if (!state.isPaused && state.raceStarted) {
        state.raceTime += dt;
        state.currentLapTime += dt;
      }
      return;
    }

    if (!state.isPaused && state.raceStarted) {
      // Update physics
      state.flightPhysics.update(
        state.playerTransform,
        state.flightInput,
        dt,
      );

      // Update camera
      _camera.followAircraft(
        state.playerTransform,
        state.speed,
        dt,
      );

      // Update race time
      state.raceTime += dt;
      state.currentLapTime += dt;
    }

    // Render frame
    _render();

    // GUARDRAIL: Throttle UI updates to prevent Flutter rebuild storm
    // This was the main cause of system crashes - notifyListeners every frame
    // triggers setState which causes full widget tree rebuilds at 60fps
    final timeSinceLastNotify = frameStartTime.difference(_lastNotifyTime).inMilliseconds;
    if (timeSinceLastNotify >= _notifyIntervalMs) {
      _lastNotifyTime = frameStartTime;
      notifyListeners();
    }
  }

  /// Render a frame
  void _render() {
    _renderer.clear();

    // Update camera aspect ratio
    _camera.aspectRatio = _canvas.width! / _canvas.height!;

    // Render ground/terrain using cached transform (prevents allocation every frame)
    _renderer.renderTerrain(
      _groundMesh,
      _groundTransform,
      _camera,
    );

    // Render checkpoints
    for (int i = 0; i < _checkpointMeshes.length; i++) {
      _renderer.render(
        _checkpointMeshes[i],
        _checkpointTransforms[i],
        _camera,
      );
    }

    // Render player aircraft
    _renderer.render(
      _aircraftMesh,
      state.playerTransform,
      _camera,
    );
  }

  /// Handle key down event
  void onKeyDown(KeyEvent event) {
    final key = event.logicalKey;

    // Throttle controls
    if (key == LogicalKeyboardKey.keyW || key == LogicalKeyboardKey.arrowUp) {
      state.flightInput.throttle = 1.0;
    }
    if (key == LogicalKeyboardKey.keyS || key == LogicalKeyboardKey.arrowDown) {
      state.flightInput.throttle = 0.0;
    }

    // Pitch controls (W/S also control pitch when combined with speed)
    if (key == LogicalKeyboardKey.keyW) {
      state.flightInput.pitch = 0.5; // Slight nose up with thrust
    }
    if (key == LogicalKeyboardKey.keyS) {
      state.flightInput.pitch = -0.5; // Nose down
    }

    // Roll/yaw controls (swapped A/D to fix inverted controls)
    if (key == LogicalKeyboardKey.keyA || key == LogicalKeyboardKey.arrowLeft) {
      state.flightInput.roll = 1.0;
      state.flightInput.yaw = 0.5;
    }
    if (key == LogicalKeyboardKey.keyD || key == LogicalKeyboardKey.arrowRight) {
      state.flightInput.roll = -1.0;
      state.flightInput.yaw = -0.5;
    }

    // Additional pitch controls
    if (key == LogicalKeyboardKey.keyQ) {
      state.flightInput.pitch = 1.0; // Full nose up
    }
    if (key == LogicalKeyboardKey.keyE) {
      state.flightInput.pitch = -1.0; // Full nose down
    }

    // Nitro
    if (key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.shiftLeft) {
      state.flightInput.nitro = true;
    }

    // Pause
    if (key == LogicalKeyboardKey.escape) {
      if (state.isPaused) {
        state.resumeRace();
      } else {
        state.pauseRace();
      }
    }

    // Camera mode toggle
    if (key == LogicalKeyboardKey.keyC) {
      _toggleCameraMode();
    }
  }

  /// Handle key up event
  void onKeyUp(KeyEvent event) {
    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.keyW || key == LogicalKeyboardKey.arrowUp) {
      state.flightInput.throttle = 0.3; // Idle throttle
      if (state.flightInput.pitch > 0) state.flightInput.pitch = 0;
    }
    if (key == LogicalKeyboardKey.keyS || key == LogicalKeyboardKey.arrowDown) {
      if (state.flightInput.pitch < 0) state.flightInput.pitch = 0;
    }

    if (key == LogicalKeyboardKey.keyA || key == LogicalKeyboardKey.arrowLeft) {
      if (state.flightInput.roll > 0) state.flightInput.roll = 0;
      if (state.flightInput.yaw > 0) state.flightInput.yaw = 0;
    }
    if (key == LogicalKeyboardKey.keyD || key == LogicalKeyboardKey.arrowRight) {
      if (state.flightInput.roll < 0) state.flightInput.roll = 0;
      if (state.flightInput.yaw < 0) state.flightInput.yaw = 0;
    }

    if (key == LogicalKeyboardKey.keyQ) {
      if (state.flightInput.pitch > 0.5) state.flightInput.pitch = 0;
    }
    if (key == LogicalKeyboardKey.keyE) {
      if (state.flightInput.pitch < -0.5) state.flightInput.pitch = 0;
    }

    if (key == LogicalKeyboardKey.space || key == LogicalKeyboardKey.shiftLeft) {
      state.flightInput.nitro = false;
    }
  }

  /// Toggle camera mode
  void _toggleCameraMode() {
    switch (_camera.mode) {
      case CameraMode.thirdPerson:
        _camera.setMode(CameraMode.chase);
        break;
      case CameraMode.chase:
        _camera.setMode(CameraMode.cockpit);
        break;
      case CameraMode.cockpit:
        _camera.setMode(CameraMode.cinematic);
        break;
      case CameraMode.cinematic:
        _camera.setMode(CameraMode.thirdPerson);
        break;
    }
  }

  /// Resize canvas
  void resize(int width, int height) {
    _renderer.resize(width, height);
    _camera.aspectRatio = width / height;
  }

  /// Get current camera mode name
  String get cameraModeString {
    switch (_camera.mode) {
      case CameraMode.thirdPerson:
        return 'Third Person';
      case CameraMode.chase:
        return 'Chase';
      case CameraMode.cockpit:
        return 'Cockpit';
      case CameraMode.cinematic:
        return 'Cinematic';
    }
  }

  @override
  void dispose() {
    stop();
    _renderer.dispose();
    super.dispose();
  }
}
