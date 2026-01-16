import 'dart:math' as math;
import 'package:vector_math/vector_math.dart';
import '../core/config/game_config.dart';
import '../data/models/vehicle.dart';

/// Physics engine for vehicle simulation
/// Handles acceleration, braking, steering, drifting, and collisions
class VehiclePhysics {
  final PhysicsConfig config;
  final NitroConfig nitroConfig;

  // GUARDRAIL: World bounds to prevent float precision loss at extreme distances
  static const double maxWorldBound = 100000.0;
  static const double minWorldBound = -100000.0;

  // GUARDRAIL: Maximum velocity to prevent physics explosions
  static const double absoluteMaxVelocity = 1000.0;

  VehiclePhysics(this.config) : nitroConfig = GameConfig.instance.nitro;

  /// Update vehicle physics for one frame
  /// deltaTime is in seconds
  void update(
    Vehicle vehicle, {
    required double deltaTime,
    required double throttle,    // 0.0 to 1.0
    required double brake,       // 0.0 to 1.0
    required double steering,    // -1.0 to 1.0
    required bool nitroActive,
  }) {
    // GUARDRAIL: Validate all inputs to prevent NaN/Infinity propagation
    if (!_validateInputs(vehicle, deltaTime, throttle, brake, steering)) {
      return; // Skip this frame if inputs are invalid
    }

    // GUARDRAIL: Clamp inputs to valid ranges
    throttle = throttle.clamp(0.0, 1.0);
    brake = brake.clamp(0.0, 1.0);
    steering = steering.clamp(-1.0, 1.0);
    deltaTime = deltaTime.clamp(0.0, 0.1); // Max 100ms per physics step

    // Get vehicle parameters with safety checks
    final maxSpeed = _safeMultiply(vehicle.maxSpeed, vehicle.damagePerformanceFactor);
    final accelForce = vehicle.accelerationForce * vehicle.damagePerformanceFactor;
    final brakeForce = vehicle.brakingForce;
    final handling = vehicle.handlingFactor;

    // Calculate forward direction from rotation
    final forward = Vector3(
      math.sin(vehicle.rotation),
      0,
      math.cos(vehicle.rotation),
    );

    // Calculate right direction
    final right = Vector3(
      math.cos(vehicle.rotation),
      0,
      -math.sin(vehicle.rotation),
    );

    // Current speed in forward direction
    final forwardSpeed = vehicle.velocity.dot(forward);
    final lateralSpeed = vehicle.velocity.dot(right);

    vehicle.currentSpeed = forwardSpeed.abs();

    // --- ACCELERATION ---
    double accelerationMagnitude = 0.0;

    if (throttle > 0 && forwardSpeed < maxSpeed) {
      // Apply acceleration
      double accel = accelForce * throttle;

      // Nitro boost
      if (nitroActive && vehicle.nitroCharge > 0) {
        accel *= nitroConfig.speedMultiplier;
        vehicle.nitroCharge -= nitroConfig.consumptionRate * deltaTime;
        vehicle.nitroCharge = vehicle.nitroCharge.clamp(0.0, nitroConfig.maxCharge);
        vehicle.isNitroActive = true;
      } else {
        vehicle.isNitroActive = false;
      }

      // Reduce acceleration at high speeds
      final speedRatio = forwardSpeed / maxSpeed;
      accel *= (1.0 - speedRatio * 0.5);

      accelerationMagnitude = accel;
    }

    // --- BRAKING ---
    if (brake > 0 && forwardSpeed > 0) {
      accelerationMagnitude -= brakeForce * brake;
    }

    // Reverse
    if (brake > 0 && forwardSpeed <= 0 && throttle == 0) {
      accelerationMagnitude = -accelForce * 0.5 * brake;
    }

    // Apply acceleration to velocity
    vehicle.velocity += forward * accelerationMagnitude * deltaTime;

    // --- STEERING ---
    if (vehicle.currentSpeed > 1.0) {
      // Steering effectiveness decreases at very high speeds
      final steeringEffectiveness = handling *
          (1.0 - (vehicle.currentSpeed / maxSpeed) * 0.3);

      final turnRate = steering *
          config.steeringSensitivity *
          steeringEffectiveness *
          deltaTime;

      vehicle.rotation += turnRate * (forwardSpeed > 0 ? 1 : -1);
      vehicle.steeringAngle = steering * 0.5; // Visual wheel turn
    }

    // --- DRIFTING ---
    _updateDrift(vehicle, steering, forwardSpeed, lateralSpeed, deltaTime);

    // --- DRAG & FRICTION ---
    // Air resistance (proportional to speed squared)
    final dragForce = config.airResistance * vehicle.currentSpeed * vehicle.currentSpeed;
    final dragDeceleration = dragForce * deltaTime;

    if (vehicle.velocity.length > dragDeceleration) {
      vehicle.velocity -= vehicle.velocity.normalized() * dragDeceleration;
    }

    // Rolling friction
    final rollingDecel = config.rollingFriction * config.gravity * deltaTime;
    if (vehicle.velocity.length > rollingDecel) {
      vehicle.velocity -= vehicle.velocity.normalized() * rollingDecel;
    } else if (throttle == 0 && brake == 0) {
      vehicle.velocity = Vector3.zero();
    }

    // Lateral friction (prevents infinite sliding)
    final lateralFriction = vehicle.isDrifting
        ? config.driftFrictionMultiplier
        : 1.0;
    final lateralDrag = lateralSpeed * lateralFriction * 5.0 * deltaTime;
    vehicle.velocity -= right * lateralDrag;

    // --- POSITION UPDATE ---
    vehicle.position += vehicle.velocity * deltaTime;

    // Keep on ground (simple ground plane)
    vehicle.position.y = 0;

    // GUARDRAIL: Clamp position to world bounds to prevent float precision loss
    vehicle.position.x = vehicle.position.x.clamp(minWorldBound, maxWorldBound);
    vehicle.position.z = vehicle.position.z.clamp(minWorldBound, maxWorldBound);

    // GUARDRAIL: Validate position didn't become NaN/Infinity
    if (_isInvalidVector(vehicle.position)) {
      print('WARNING: Vehicle position became invalid, resetting to origin');
      vehicle.position = Vector3.zero();
      vehicle.velocity = Vector3.zero();
    }

    // --- NITRO RECHARGE ---
    if (!vehicle.isNitroActive && vehicle.nitroCharge < nitroConfig.maxCharge) {
      vehicle.nitroCharge += nitroConfig.rechargeRate * deltaTime;
      vehicle.nitroCharge = vehicle.nitroCharge.clamp(0.0, nitroConfig.maxCharge);
    }

    // Clamp max velocity (use stricter of config or absolute max)
    final effectiveMaxVelocity = math.min(config.maxVelocity, absoluteMaxVelocity);
    if (vehicle.velocity.length > effectiveMaxVelocity) {
      vehicle.velocity = vehicle.velocity.normalized() * effectiveMaxVelocity;
    }

    // GUARDRAIL: Validate velocity didn't become NaN/Infinity
    if (_isInvalidVector(vehicle.velocity)) {
      print('WARNING: Vehicle velocity became invalid, resetting to zero');
      vehicle.velocity = Vector3.zero();
    }
  }

  void _updateDrift(
    Vehicle vehicle,
    double steering,
    double forwardSpeed,
    double lateralSpeed,
    double deltaTime,
  ) {
    final lateralRatio = lateralSpeed.abs() /
        (forwardSpeed.abs() + 1.0);

    // Enter drift when turning sharply at speed
    if (!vehicle.isDrifting) {
      if (lateralRatio > config.driftThreshold &&
          forwardSpeed > 30 &&
          steering.abs() > 0.5) {
        vehicle.isDrifting = true;
      }
    }

    // Exit drift
    if (vehicle.isDrifting) {
      if (lateralRatio < config.driftThreshold * 0.5 ||
          forwardSpeed < 20 ||
          steering.abs() < 0.2) {
        vehicle.isDrifting = false;
        vehicle.driftAngle = 0;
      }
    }

    // Update drift angle for visuals
    if (vehicle.isDrifting) {
      final targetDriftAngle = steering * 0.5;
      vehicle.driftAngle += (targetDriftAngle - vehicle.driftAngle) * 5.0 * deltaTime;
    } else {
      vehicle.driftAngle *= 0.9;
    }
  }

  /// Check collision between two vehicles
  CollisionResult? checkVehicleCollision(Vehicle a, Vehicle b) {
    const vehicleRadius = 2.0; // Simplified collision sphere

    final distance = (a.position - b.position).length;
    if (distance < vehicleRadius * 2) {
      final normal = (a.position - b.position).normalized();
      final penetration = vehicleRadius * 2 - distance;

      return CollisionResult(
        normal: normal,
        penetration: penetration,
        relativeVelocity: a.velocity - b.velocity,
      );
    }
    return null;
  }

  /// Resolve collision between two vehicles
  void resolveVehicleCollision(Vehicle a, Vehicle b, CollisionResult collision) {
    // Separate vehicles
    final separation = collision.normal * (collision.penetration / 2);
    a.position += separation;
    b.position -= separation;

    // Calculate impulse (simplified elastic collision)
    const restitution = 0.3; // Bounciness
    final relativeVelocityNormal = collision.relativeVelocity.dot(collision.normal);

    if (relativeVelocityNormal > 0) return; // Moving apart

    final impulseMagnitude = -(1 + restitution) * relativeVelocityNormal / 2;
    final impulse = collision.normal * impulseMagnitude;

    a.velocity += impulse;
    b.velocity -= impulse;

    // Apply damage based on impact
    final impactSpeed = collision.relativeVelocity.length;
    if (impactSpeed > 10) {
      final damage = (impactSpeed - 10) * 0.5;
      a.applyDamage(damage);
      b.applyDamage(damage);
    }
  }

  /// Check collision with track boundary
  bool checkBoundaryCollision(Vehicle vehicle, double trackWidth) {
    // Simplified: check if vehicle is too far from center
    final distanceFromCenter = math.sqrt(
      vehicle.position.x * vehicle.position.x +
      vehicle.position.z * vehicle.position.z,
    );

    return distanceFromCenter > trackWidth;
  }

  // ========== GUARDRAIL HELPER FUNCTIONS ==========

  /// Validate all physics inputs are safe values
  bool _validateInputs(Vehicle vehicle, double deltaTime, double throttle,
      double brake, double steering) {
    // Check for NaN/Infinity in inputs
    if (deltaTime.isNaN || deltaTime.isInfinite) {
      print('WARNING: Invalid deltaTime: $deltaTime');
      return false;
    }
    if (throttle.isNaN || throttle.isInfinite) {
      print('WARNING: Invalid throttle: $throttle');
      return false;
    }
    if (brake.isNaN || brake.isInfinite) {
      print('WARNING: Invalid brake: $brake');
      return false;
    }
    if (steering.isNaN || steering.isInfinite) {
      print('WARNING: Invalid steering: $steering');
      return false;
    }

    // Check vehicle stats
    if (vehicle.maxSpeed.isNaN ||
        vehicle.maxSpeed.isInfinite ||
        vehicle.maxSpeed <= 0) {
      print('WARNING: Invalid vehicle maxSpeed: ${vehicle.maxSpeed}');
      return false;
    }
    if (vehicle.damagePerformanceFactor.isNaN ||
        vehicle.damagePerformanceFactor.isInfinite) {
      print('WARNING: Invalid damagePerformanceFactor');
      return false;
    }

    return true;
  }

  /// Check if a vector contains invalid values
  bool _isInvalidVector(Vector3 v) {
    return v.x.isNaN ||
        v.x.isInfinite ||
        v.y.isNaN ||
        v.y.isInfinite ||
        v.z.isNaN ||
        v.z.isInfinite;
  }

  /// Safe multiplication that returns 0 if result would be invalid
  double _safeMultiply(double a, double b) {
    final result = a * b;
    if (result.isNaN || result.isInfinite) {
      return 0.0;
    }
    return result;
  }
}

/// Result of a collision check
class CollisionResult {
  final Vector3 normal;
  final double penetration;
  final Vector3 relativeVelocity;

  CollisionResult({
    required this.normal,
    required this.penetration,
    required this.relativeVelocity,
  });
}
