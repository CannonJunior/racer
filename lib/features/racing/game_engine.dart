import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vector_math/vector_math.dart' hide Colors;

import '../../core/config/game_config.dart';
import '../../core/config/vehicle_config.dart';
import '../../data/models/vehicle.dart';
import '../../physics/vehicle_physics.dart';
import 'racing_state.dart';

/// Main game engine that coordinates all systems
/// Handles the game loop, physics, and state updates
class GameEngine with ChangeNotifier {
  // Core systems
  late VehiclePhysics physics;
  late RacingState state;

  // Timing
  DateTime _lastFrameTime = DateTime.now();
  double _accumulator = 0;
  static const double _fixedTimeStep = 1.0 / 60.0; // 60 FPS physics

  // GUARDRAIL: Maximum physics iterations per frame to prevent spiral of death
  static const int _maxPhysicsIterations = 10;

  // GUARDRAIL: Error tracking for crash prevention
  int _consecutiveFrameErrors = 0;
  static const int _maxConsecutiveErrors = 60; // 1 second at 60 FPS

  // Input state
  final Set<LogicalKeyboardKey> _keysDown = {};

  // Game loop control
  bool _isRunning = false;
  Timer? _gameLoopTimer;

  // Callbacks
  void Function(RacingState state)? onStateUpdate;
  void Function()? onRaceFinished;

  // GUARDRAIL: Throttle UI updates to prevent system crash
  DateTime _lastNotifyTime = DateTime.now();
  static const int _notifyIntervalMs = 100; // 10 updates per second max

  GameEngine() {
    state = RacingState();
  }

  /// Initialize the game engine
  Future<void> initialize() async {
    // Load configurations
    await GameConfig.load();
    await VehicleConfig.load();

    // Initialize physics
    physics = VehiclePhysics(GameConfig.instance.physics);

    // Create player vehicle
    final starterVehicle = VehicleConfig.instance.starterVehicles.first;
    state.playerVehicle = Vehicle.fromStarter(starterVehicle);
    state.playerVehicle!.position = Vector3(0, 0, 0);

    // Create AI vehicles
    _createAIVehicles();
  }

  void _createAIVehicles() {
    state.aiVehicles.clear();

    // Create 5 AI opponents
    final colors = [
      '#2196F3', // Blue
      '#4CAF50', // Green
      '#FF9800', // Orange
      '#9C27B0', // Purple
      '#00BCD4', // Cyan
    ];

    for (int i = 0; i < 5; i++) {
      final vehicle = Vehicle(
        id: 'ai_${i + 1}',
        name: 'Racer ${i + 2}',
        vehicleClass: 'rookie',
        baseStats: VehicleStats(
          speed: 60 + i * 2,
          acceleration: 65 + i,
          handling: 70 - i,
          braking: 65,
          durability: 70,
        ),
        colorPrimary: colors[i],
      );

      // Position on starting grid
      final row = (i + 1) ~/ 2;
      final side = (i + 1) % 2 == 0 ? -1 : 1;
      vehicle.position = Vector3(side * 1.5, 0, -(row + 1) * 15.0);
      vehicle.rotation = 0;

      state.aiVehicles.add(vehicle);
    }
  }

  /// Start the game loop
  void start() {
    if (_isRunning) return;
    _isRunning = true;
    _lastFrameTime = DateTime.now();

    // Use a Timer for the game loop (roughly 60 FPS)
    _gameLoopTimer = Timer.periodic(
      const Duration(milliseconds: 16),
      (_) => _gameLoop(),
    );
  }

  /// Stop the game loop
  void stop() {
    _isRunning = false;
    _gameLoopTimer?.cancel();
    _gameLoopTimer = null;
  }

  /// Start a new race
  void startRace() {
    state.reset();
    state.startCountdown();
  }

  /// Handle key down event
  void onKeyDown(KeyEvent event) {
    _keysDown.add(event.logicalKey);
  }

  /// Handle key up event
  void onKeyUp(KeyEvent event) {
    _keysDown.remove(event.logicalKey);
  }

  /// Check if a key is pressed
  bool isKeyPressed(LogicalKeyboardKey key) => _keysDown.contains(key);

  void _gameLoop() {
    if (!_isRunning) return;

    try {
      // Calculate delta time
      final now = DateTime.now();
      var deltaTime = now.difference(_lastFrameTime).inMicroseconds / 1000000.0;
      _lastFrameTime = now;

      // GUARDRAIL: Validate delta time to prevent NaN/Infinity propagation
      if (deltaTime.isNaN || deltaTime.isInfinite || deltaTime < 0) {
        print('WARNING: Invalid deltaTime detected ($deltaTime), skipping frame');
        _consecutiveFrameErrors++;
        _checkErrorThreshold();
        return;
      }

      // Cap delta time to prevent spiral of death
      if (deltaTime > 0.25) deltaTime = 0.25;

      // Process input
      final input = _processInput();

      // Handle pause
      if (input.pause) {
        if (state.phase == RacePhase.racing) {
          state.pauseRace();
        } else if (state.phase == RacePhase.paused) {
          state.resumeRace();
        }
      }

      // GUARDRAIL: Fixed timestep physics update with iteration limit
      _accumulator += deltaTime;

      // Prevent accumulator from growing unboundedly (e.g., if tab was backgrounded)
      if (_accumulator > _fixedTimeStep * _maxPhysicsIterations) {
        print('WARNING: Physics accumulator overflow, clamping to prevent freeze');
        _accumulator = _fixedTimeStep * _maxPhysicsIterations;
      }

      int iterations = 0;
      while (_accumulator >= _fixedTimeStep && iterations < _maxPhysicsIterations) {
        _updatePhysics(_fixedTimeStep, input);
        _accumulator -= _fixedTimeStep;
        iterations++;
      }

      // Update game state
      _updateGameState(deltaTime);

      // Reset error counter on successful frame
      _consecutiveFrameErrors = 0;

      // GUARDRAIL: Throttle UI updates to prevent Flutter rebuild storm
      // notifyListeners every frame triggers setState causing full widget rebuilds at 60fps
      final timeSinceLastNotify = now.difference(_lastNotifyTime).inMilliseconds;
      if (timeSinceLastNotify >= _notifyIntervalMs) {
        _lastNotifyTime = now;
        notifyListeners();
        // Notify external listeners (also throttled)
        onStateUpdate?.call(state);
      }
    } catch (e, stackTrace) {
      print('ERROR in game loop: $e');
      print('Stack trace: $stackTrace');
      _consecutiveFrameErrors++;
      _checkErrorThreshold();
    }
  }

  /// GUARDRAIL: Check if we've exceeded error threshold and should stop
  void _checkErrorThreshold() {
    if (_consecutiveFrameErrors >= _maxConsecutiveErrors) {
      print('CRITICAL: Too many consecutive frame errors, stopping game loop');
      stop();
      // Reset state to prevent crash on restart
      _accumulator = 0;
      _consecutiveFrameErrors = 0;
    }
  }

  _InputState _processInput() {
    double throttle = 0.0;
    double brake = 0.0;
    double steering = 0.0;
    bool nitro = false;
    bool pause = false;

    // Throttle
    if (isKeyPressed(LogicalKeyboardKey.keyW) ||
        isKeyPressed(LogicalKeyboardKey.arrowUp)) {
      throttle = 1.0;
    }

    // Brake
    if (isKeyPressed(LogicalKeyboardKey.keyS) ||
        isKeyPressed(LogicalKeyboardKey.arrowDown)) {
      brake = 1.0;
    }

    // Steering
    if (isKeyPressed(LogicalKeyboardKey.keyA) ||
        isKeyPressed(LogicalKeyboardKey.arrowLeft)) {
      steering += 1.0;
    }
    if (isKeyPressed(LogicalKeyboardKey.keyD) ||
        isKeyPressed(LogicalKeyboardKey.arrowRight)) {
      steering -= 1.0;
    }

    // Nitro
    if (isKeyPressed(LogicalKeyboardKey.space) ||
        isKeyPressed(LogicalKeyboardKey.shiftLeft)) {
      nitro = true;
    }

    // Pause (only on key down, not held)
    if (isKeyPressed(LogicalKeyboardKey.escape)) {
      pause = true;
      _keysDown.remove(LogicalKeyboardKey.escape);
    }

    return _InputState(
      throttle: throttle,
      brake: brake,
      steering: steering,
      nitro: nitro,
      pause: pause,
    );
  }

  void _updatePhysics(double dt, _InputState input) {
    if (state.phase != RacePhase.racing) return;

    // Update player vehicle physics
    if (state.playerVehicle != null) {
      physics.update(
        state.playerVehicle!,
        deltaTime: dt,
        throttle: input.throttle,
        brake: input.brake,
        steering: input.steering,
        nitroActive: input.nitro,
      );

      // Keep player on track (simple bounds)
      state.playerVehicle!.position.x =
          state.playerVehicle!.position.x.clamp(-15.0, 15.0);
    }

    // Update AI vehicles
    for (final aiVehicle in state.aiVehicles) {
      _updateAIVehicle(aiVehicle, dt);
    }

    // Check collisions
    _checkCollisions();
  }

  void _updateAIVehicle(Vehicle vehicle, double dt) {
    // Simple AI: drive forward with some variation
    final targetSpeed = 80 + (vehicle.hashCode % 40);
    final throttle = vehicle.currentSpeed < targetSpeed ? 1.0 : 0.3;

    // Random steering to add variety
    final steerBias = ((vehicle.hashCode % 100) - 50) / 200.0;
    final steering = (-vehicle.position.x * 0.1 + steerBias).clamp(-0.5, 0.5);

    physics.update(
      vehicle,
      deltaTime: dt,
      throttle: throttle,
      brake: 0,
      steering: steering,
      nitroActive: false,
    );

    // Keep AI on track
    vehicle.position.x = vehicle.position.x.clamp(-12.0, 12.0);
  }

  void _checkCollisions() {
    final allVehicles = state.allVehicles;

    // Check vehicle-vehicle collisions
    for (int i = 0; i < allVehicles.length; i++) {
      for (int j = i + 1; j < allVehicles.length; j++) {
        final collision = physics.checkVehicleCollision(
          allVehicles[i],
          allVehicles[j],
        );
        if (collision != null) {
          physics.resolveVehicleCollision(
            allVehicles[i],
            allVehicles[j],
            collision,
          );
        }
      }
    }
  }

  void _updateGameState(double dt) {
    switch (state.phase) {
      case RacePhase.countdown:
        state.countdownTimer -= dt;
        if (state.countdownTimer <= 0) {
          state.startRace();
        }
        break;

      case RacePhase.racing:
        state.raceTime += dt;

        // Update lap times
        if (state.playerVehicle != null) {
          state.playerVehicle!.lapTime += dt;
          state.playerVehicle!.totalTime += dt;
        }
        for (final vehicle in state.aiVehicles) {
          vehicle.lapTime += dt;
          vehicle.totalTime += dt;
        }

        // Update positions based on Z progress
        _updateRacePositions();

        // Check for lap completion (simplified: every 500 units)
        final lapDistance = 500.0;

        if (state.playerVehicle != null) {
          final currentLapProgress =
              state.playerVehicle!.position.z / lapDistance;
          if (currentLapProgress >= state.playerVehicle!.currentLap + 1) {
            state.recordLap(
              state.playerVehicle!,
              state.playerVehicle!.lapTime,
            );

            if (state.isRaceComplete(state.playerVehicle!)) {
              state.finishRace();
              onRaceFinished?.call();
            }
          }
        }

        // Update AI lap completion
        for (final vehicle in state.aiVehicles) {
          final lapProgress = vehicle.position.z / lapDistance;
          if (lapProgress >= vehicle.currentLap + 1) {
            vehicle.currentLap++;
            vehicle.lapTime = 0;
          }
        }
        break;

      case RacePhase.paused:
        // Nothing to update
        break;

      case RacePhase.finished:
        // Nothing to update
        break;

      case RacePhase.preRace:
        // Waiting for race to start
        break;
    }
  }

  void _updateRacePositions() {
    final vehicles = state.allVehicles;

    // Sort by total progress (laps * lapDistance + current Z)
    vehicles.sort((a, b) {
      final progressA = a.currentLap * 500 + a.position.z;
      final progressB = b.currentLap * 500 + b.position.z;
      return progressB.compareTo(progressA);
    });

    // Assign positions
    for (int i = 0; i < vehicles.length; i++) {
      vehicles[i].position_in_race = i + 1;
    }
  }

  /// Dispose of resources
  @override
  void dispose() {
    stop();
    super.dispose();
  }
}

class _InputState {
  final double throttle;
  final double brake;
  final double steering;
  final bool nitro;
  final bool pause;

  _InputState({
    required this.throttle,
    required this.brake,
    required this.steering,
    required this.nitro,
    required this.pause,
  });
}
