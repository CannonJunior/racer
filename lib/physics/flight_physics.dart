import 'dart:math' as math;
import 'package:vector_math/vector_math.dart';
import '../rendering3d/math/transform3d.dart';

/// Flight physics configuration loaded from JSON
class FlightConfig {
  /// Maximum thrust force
  final double maxThrust;

  /// Thrust acceleration rate
  final double thrustAcceleration;

  /// Air drag coefficient
  final double dragCoefficient;

  /// Lift coefficient
  final double liftCoefficient;

  /// Turn rates (degrees per second)
  final double pitchRate;
  final double yawRate;
  final double rollRate;

  /// Maximum rotation angles
  final double maxPitch;
  final double maxRoll;

  /// Auto-leveling strength (0 = none, 1 = instant)
  final double autoLevel;

  /// Minimum altitude
  final double minAltitude;

  /// Nitro/afterburner settings
  final double nitroMultiplier;
  final double nitroCapacity;
  final double nitroDrainRate;
  final double nitroRechargeRate;

  const FlightConfig({
    this.maxThrust = 500.0,
    this.thrustAcceleration = 200.0,
    this.dragCoefficient = 0.02,
    this.liftCoefficient = 0.5,
    this.pitchRate = 60.0,
    this.yawRate = 45.0,
    this.rollRate = 90.0,
    this.maxPitch = 60.0,
    this.maxRoll = 70.0,
    this.autoLevel = 0.3,
    this.minAltitude = 5.0,
    this.nitroMultiplier = 1.8,
    this.nitroCapacity = 100.0,
    this.nitroDrainRate = 25.0,
    this.nitroRechargeRate = 10.0,
  });

  factory FlightConfig.fromJson(Map<String, dynamic> json) {
    return FlightConfig(
      maxThrust: (json['maxThrust'] ?? 500.0).toDouble(),
      thrustAcceleration: (json['thrustAcceleration'] ?? 200.0).toDouble(),
      dragCoefficient: (json['dragCoefficient'] ?? 0.02).toDouble(),
      liftCoefficient: (json['liftCoefficient'] ?? 0.5).toDouble(),
      pitchRate: (json['pitchRate'] ?? 60.0).toDouble(),
      yawRate: (json['yawRate'] ?? 45.0).toDouble(),
      rollRate: (json['rollRate'] ?? 90.0).toDouble(),
      maxPitch: (json['maxPitch'] ?? 60.0).toDouble(),
      maxRoll: (json['maxRoll'] ?? 70.0).toDouble(),
      autoLevel: (json['autoLevel'] ?? 0.3).toDouble(),
      minAltitude: (json['minAltitude'] ?? 5.0).toDouble(),
      nitroMultiplier: (json['nitroMultiplier'] ?? 1.8).toDouble(),
      nitroCapacity: (json['nitroCapacity'] ?? 100.0).toDouble(),
      nitroDrainRate: (json['nitroDrainRate'] ?? 25.0).toDouble(),
      nitroRechargeRate: (json['nitroRechargeRate'] ?? 10.0).toDouble(),
    );
  }
}

/// Input state for flight controls
class FlightInput {
  /// Throttle: -1.0 (brake) to 1.0 (full thrust)
  double throttle = 0.0;

  /// Pitch: -1.0 (nose down) to 1.0 (nose up)
  double pitch = 0.0;

  /// Yaw: -1.0 (left) to 1.0 (right)
  double yaw = 0.0;

  /// Roll: -1.0 (left) to 1.0 (right)
  double roll = 0.0;

  /// Nitro/afterburner active
  bool nitro = false;

  void reset() {
    throttle = 0.0;
    pitch = 0.0;
    yaw = 0.0;
    roll = 0.0;
    nitro = false;
  }
}

/// Flight physics state
class FlightState {
  /// Current velocity vector
  Vector3 velocity = Vector3.zero();

  /// Current speed (magnitude of velocity)
  double get speed => velocity.length;

  /// Current thrust level (0 to 1)
  double thrust = 0.0;

  /// Nitro fuel remaining
  double nitroFuel = 100.0;

  /// Is nitro currently active
  bool isNitroActive = false;

  /// Is aircraft stalled (too slow for lift)
  bool isStalled = false;

  /// Current G-force (for effects)
  double gForce = 1.0;
}

/// FlightPhysics - Handles 3D flight mechanics for the aircraft
///
/// Simulates thrust, lift, drag, and rotation for arcade-style flight.
class FlightPhysics {
  final FlightConfig config;
  final FlightState state = FlightState();

  /// Minimum speed for sustained flight
  final double stallSpeed = 50.0;

  FlightPhysics({FlightConfig? config}) : config = config ?? const FlightConfig();

  /// Update physics simulation
  ///
  /// Parameters:
  /// - transform: Aircraft's current transform (modified in place)
  /// - input: Current control inputs
  /// - dt: Delta time in seconds
  void update(Transform3d transform, FlightInput input, double dt) {
    // Update thrust
    _updateThrust(input, dt);

    // Update rotation (pitch, yaw, roll)
    _updateRotation(transform, input, dt);

    // Calculate forces
    final thrustForce = _calculateThrust(transform);
    final dragForce = _calculateDrag();
    final liftForce = _calculateLift(transform);
    final gravity = Vector3(0, -9.81 * 2, 0); // Reduced gravity for arcade feel

    // Sum forces and apply acceleration
    final totalForce = thrustForce + dragForce + liftForce + gravity;
    state.velocity += totalForce * dt;

    // Update position
    transform.position += state.velocity * dt;

    // Enforce minimum altitude
    if (transform.position.y < config.minAltitude) {
      transform.position.y = config.minAltitude;
      if (state.velocity.y < 0) {
        state.velocity.y = 0;
      }
    }

    // Check for stall
    state.isStalled = state.speed < stallSpeed && transform.position.y > config.minAltitude + 10;

    // Update nitro
    _updateNitro(input, dt);

    // Calculate G-force (for effects)
    _calculateGForce(transform, dt);

    // Auto-level if no input
    _autoLevel(transform, input, dt);
  }

  /// Update thrust based on input
  void _updateThrust(FlightInput input, double dt) {
    final targetThrust = input.throttle.clamp(0.0, 1.0);
    final acceleration = config.thrustAcceleration * dt;

    if (targetThrust > state.thrust) {
      state.thrust = math.min(state.thrust + acceleration, targetThrust);
    } else {
      state.thrust = math.max(state.thrust - acceleration * 2, targetThrust);
    }
  }

  /// Update aircraft rotation
  void _updateRotation(Transform3d transform, FlightInput input, double dt) {
    // Apply pitch (nose up/down)
    if (input.pitch != 0) {
      final pitchDelta = input.pitch * config.pitchRate * dt;
      transform.rotation.x = (transform.rotation.x + pitchDelta)
          .clamp(-config.maxPitch, config.maxPitch);
    }

    // Apply yaw (turning left/right)
    // Yaw is enhanced by roll (banked turns)
    final rollFactor = math.sin(radians(transform.rotation.z));
    final effectiveYaw = input.yaw + rollFactor * 0.5;
    if (effectiveYaw != 0) {
      final yawDelta = effectiveYaw * config.yawRate * dt;
      transform.rotation.y += yawDelta;
    }

    // Apply roll (banking)
    if (input.roll != 0) {
      final rollDelta = input.roll * config.rollRate * dt;
      transform.rotation.z = (transform.rotation.z + rollDelta)
          .clamp(-config.maxRoll, config.maxRoll);
    }

    // Normalize rotation
    transform.normalizeRotation();
  }

  /// Calculate thrust force vector
  Vector3 _calculateThrust(Transform3d transform) {
    double thrustMagnitude = state.thrust * config.maxThrust;

    // Apply nitro boost
    if (state.isNitroActive) {
      thrustMagnitude *= config.nitroMultiplier;
    }

    // Thrust acts in forward direction
    return transform.forward * thrustMagnitude;
  }

  /// Calculate drag force (opposes velocity)
  Vector3 _calculateDrag() {
    if (state.speed < 0.01) return Vector3.zero();

    // Drag increases with square of speed
    final dragMagnitude = config.dragCoefficient * state.speed * state.speed;
    return state.velocity.normalized() * -dragMagnitude;
  }

  /// Calculate lift force (perpendicular to velocity)
  Vector3 _calculateLift(Transform3d transform) {
    if (state.speed < stallSpeed * 0.5) return Vector3.zero();

    // Lift is based on speed and pitch
    final speedFactor = (state.speed / 200.0).clamp(0.0, 1.0);
    final pitchFactor = math.cos(radians(transform.rotation.x));

    final liftMagnitude = config.liftCoefficient * speedFactor * pitchFactor * 30;

    // Lift acts in aircraft's up direction
    return transform.up * liftMagnitude;
  }

  /// Update nitro fuel and state
  void _updateNitro(FlightInput input, double dt) {
    if (input.nitro && state.nitroFuel > 0 && state.thrust > 0.5) {
      state.isNitroActive = true;
      state.nitroFuel = math.max(0, state.nitroFuel - config.nitroDrainRate * dt);
    } else {
      state.isNitroActive = false;
      // Recharge when not using
      if (!input.nitro && state.nitroFuel < config.nitroCapacity) {
        state.nitroFuel = math.min(
          config.nitroCapacity,
          state.nitroFuel + config.nitroRechargeRate * dt,
        );
      }
    }
  }

  /// Calculate G-force for effects
  void _calculateGForce(Transform3d transform, double dt) {
    // G-force based on velocity change and rotation
    final turnRate = (transform.rotation.y / 180.0).abs();
    final pitchRate = (transform.rotation.x / 45.0).abs();

    final targetG = 1.0 + turnRate * 2 + pitchRate;
    state.gForce = state.gForce + (targetG - state.gForce) * dt * 3;
  }

  /// Auto-level when no input
  void _autoLevel(Transform3d transform, FlightInput input, double dt) {
    if (config.autoLevel <= 0) return;

    // Only auto-level if no pitch/roll input
    if (input.pitch == 0) {
      transform.rotation.x *= 1.0 - config.autoLevel * dt;
    }
    if (input.roll == 0) {
      transform.rotation.z *= 1.0 - config.autoLevel * dt;
    }
  }

  /// Get current speed in "units" for display
  double get displaySpeed => state.speed;

  /// Get nitro percentage (0-100)
  double get nitroPercent => state.nitroFuel / config.nitroCapacity * 100;

  /// Get altitude
  double getAltitude(Transform3d transform) => transform.position.y;
}
