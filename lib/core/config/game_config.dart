import 'dart:convert';
import 'package:flutter/services.dart';

/// Central game configuration loaded from JSON files.
/// All game balance values are configured here, never hard-coded.
class GameConfig {
  static GameConfig? _instance;

  late final GameSettings game;
  late final PhysicsConfig physics;
  late final CameraConfig camera;
  late final RaceConfig race;
  late final NitroConfig nitro;
  late final VisualEffectsConfig visualEffects;

  GameConfig._();

  static GameConfig get instance {
    if (_instance == null) {
      throw StateError('GameConfig not initialized. Call GameConfig.load() first.');
    }
    return _instance!;
  }

  /// Load configuration from assets
  static Future<GameConfig> load() async {
    if (_instance != null) return _instance!;

    final config = GameConfig._();

    final jsonString = await rootBundle.loadString('assets/config/game_config.json');
    final json = jsonDecode(jsonString) as Map<String, dynamic>;

    config.game = GameSettings.fromJson(json['game']);
    config.physics = PhysicsConfig.fromJson(json['physics']);
    config.camera = CameraConfig.fromJson(json['camera']);
    config.race = RaceConfig.fromJson(json['race']);
    config.nitro = NitroConfig.fromJson(json['nitro']);
    config.visualEffects = VisualEffectsConfig.fromJson(json['visual_effects']);

    _instance = config;
    return config;
  }

  /// Reload configuration (useful for development hot-reload)
  static Future<void> reload() async {
    _instance = null;
    await load();
  }
}

class GameSettings {
  final String title;
  final String version;
  final int targetFps;
  final int serverPort;

  GameSettings({
    required this.title,
    required this.version,
    required this.targetFps,
    required this.serverPort,
  });

  factory GameSettings.fromJson(Map<String, dynamic> json) {
    return GameSettings(
      title: json['title'] as String,
      version: json['version'] as String,
      targetFps: json['target_fps'] as int,
      serverPort: json['server_port'] as int,
    );
  }

  double get targetFrameTime => 1000.0 / targetFps;
}

class PhysicsConfig {
  final double gravity;
  final double airResistance;
  final double rollingFriction;
  final double maxVelocity;
  final double accelerationBase;
  final double brakingForce;
  final double steeringSensitivity;
  final double driftThreshold;
  final double driftFrictionMultiplier;

  PhysicsConfig({
    required this.gravity,
    required this.airResistance,
    required this.rollingFriction,
    required this.maxVelocity,
    required this.accelerationBase,
    required this.brakingForce,
    required this.steeringSensitivity,
    required this.driftThreshold,
    required this.driftFrictionMultiplier,
  });

  factory PhysicsConfig.fromJson(Map<String, dynamic> json) {
    return PhysicsConfig(
      gravity: (json['gravity'] as num).toDouble(),
      airResistance: (json['air_resistance'] as num).toDouble(),
      rollingFriction: (json['rolling_friction'] as num).toDouble(),
      maxVelocity: (json['max_velocity'] as num).toDouble(),
      accelerationBase: (json['acceleration_base'] as num).toDouble(),
      brakingForce: (json['braking_force'] as num).toDouble(),
      steeringSensitivity: (json['steering_sensitivity'] as num).toDouble(),
      driftThreshold: (json['drift_threshold'] as num).toDouble(),
      driftFrictionMultiplier: (json['drift_friction_multiplier'] as num).toDouble(),
    );
  }
}

class CameraConfig {
  final double fovMin;
  final double fovMax;
  final double fovSpeedFactor;
  final double chaseDistance;
  final double chaseHeight;
  final double chaseSmoothing;
  final double hoodOffsetY;
  final double hoodOffsetZ;

  CameraConfig({
    required this.fovMin,
    required this.fovMax,
    required this.fovSpeedFactor,
    required this.chaseDistance,
    required this.chaseHeight,
    required this.chaseSmoothing,
    required this.hoodOffsetY,
    required this.hoodOffsetZ,
  });

  factory CameraConfig.fromJson(Map<String, dynamic> json) {
    return CameraConfig(
      fovMin: (json['fov_min'] as num).toDouble(),
      fovMax: (json['fov_max'] as num).toDouble(),
      fovSpeedFactor: (json['fov_speed_factor'] as num).toDouble(),
      chaseDistance: (json['chase_distance'] as num).toDouble(),
      chaseHeight: (json['chase_height'] as num).toDouble(),
      chaseSmoothing: (json['chase_smoothing'] as num).toDouble(),
      hoodOffsetY: (json['hood_offset_y'] as num).toDouble(),
      hoodOffsetZ: (json['hood_offset_z'] as num).toDouble(),
    );
  }

  /// Calculate dynamic FOV based on current speed
  double calculateFov(double speed, double maxSpeed) {
    final speedRatio = (speed / maxSpeed).clamp(0.0, 1.0);
    return fovMin + (fovMax - fovMin) * speedRatio * fovSpeedFactor * 10;
  }
}

class RaceConfig {
  final int countdownSeconds;
  final int lapCountDefault;
  final int positionUpdateIntervalMs;
  final double checkpointTolerance;

  RaceConfig({
    required this.countdownSeconds,
    required this.lapCountDefault,
    required this.positionUpdateIntervalMs,
    required this.checkpointTolerance,
  });

  factory RaceConfig.fromJson(Map<String, dynamic> json) {
    return RaceConfig(
      countdownSeconds: json['countdown_seconds'] as int,
      lapCountDefault: json['lap_count_default'] as int,
      positionUpdateIntervalMs: json['position_update_interval_ms'] as int,
      checkpointTolerance: (json['checkpoint_tolerance'] as num).toDouble(),
    );
  }
}

class NitroConfig {
  final double maxCharge;
  final double consumptionRate;
  final double rechargeRate;
  final double speedMultiplier;
  final double durationMaxSeconds;

  NitroConfig({
    required this.maxCharge,
    required this.consumptionRate,
    required this.rechargeRate,
    required this.speedMultiplier,
    required this.durationMaxSeconds,
  });

  factory NitroConfig.fromJson(Map<String, dynamic> json) {
    return NitroConfig(
      maxCharge: (json['max_charge'] as num).toDouble(),
      consumptionRate: (json['consumption_rate'] as num).toDouble(),
      rechargeRate: (json['recharge_rate'] as num).toDouble(),
      speedMultiplier: (json['speed_multiplier'] as num).toDouble(),
      durationMaxSeconds: (json['duration_max_seconds'] as num).toDouble(),
    );
  }
}

class VisualEffectsConfig {
  final double motionBlurIntensity;
  final double speedLinesThreshold;
  final double screenShakeIntensity;
  final double particleDensity;

  VisualEffectsConfig({
    required this.motionBlurIntensity,
    required this.speedLinesThreshold,
    required this.screenShakeIntensity,
    required this.particleDensity,
  });

  factory VisualEffectsConfig.fromJson(Map<String, dynamic> json) {
    return VisualEffectsConfig(
      motionBlurIntensity: (json['motion_blur_intensity'] as num).toDouble(),
      speedLinesThreshold: (json['speed_lines_threshold'] as num).toDouble(),
      screenShakeIntensity: (json['screen_shake_intensity'] as num).toDouble(),
      particleDensity: (json['particle_density'] as num).toDouble(),
    );
  }
}
