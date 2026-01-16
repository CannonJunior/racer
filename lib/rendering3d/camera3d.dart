import 'dart:math' as math;
import 'package:vector_math/vector_math.dart';
import 'math/transform3d.dart';

/// Camera Mode for aircraft following
enum CameraMode {
  thirdPerson,  // Behind and above the aircraft
  cockpit,      // First person inside cockpit
  chase,        // Dynamic chase camera
  cinematic,    // Smooth cinematic angles
}

/// Camera3D - 3D perspective camera optimized for aircraft following
///
/// Provides smooth 3rd person view with dynamic adjustments based on speed.
class Camera3D {
  /// Transform for camera position and rotation
  final Transform3d transform;

  /// Field of view (degrees) - increases with speed
  double fov;
  final double baseFov;
  final double maxFov;

  /// Aspect ratio (width / height)
  double aspectRatio;

  /// Near/far clipping planes
  final double near;
  final double far;

  /// Target position to look at
  Vector3? _target;

  /// Current camera mode
  CameraMode _mode = CameraMode.thirdPerson;

  /// Third-person camera settings
  double _followDistance = 12.0;  // Distance behind aircraft
  double _followHeight = 4.0;      // Height above aircraft
  double _followLag = 0.08;        // Camera lag (0 = instant, 1 = frozen)

  /// Speed-based camera effects
  double _currentSpeed = 0.0;
  double _shakeIntensity = 0.0;
  final double _maxShake = 0.3;

  // GUARDRAIL: Reuse Random instance instead of creating new one each frame
  final math.Random _shakeRandom = math.Random();

  /// Smooth camera interpolation
  final double _positionLerpSpeed = 6.0;

  Camera3D({
    Vector3? position,
    Vector3? rotation,
    this.baseFov = 70.0,
    this.maxFov = 110.0,
    this.aspectRatio = 16.0 / 9.0,
    this.near = 0.1,
    this.far = 2000.0,
  })  : fov = baseFov,
        transform = Transform3d(
          position: position ?? Vector3(0, 10, 20),
          rotation: rotation ?? Vector3(-15, 0, 0),
        );

  /// Get the view matrix for rendering
  Matrix4 getViewMatrix() {
    if (_target != null) {
      return makeViewMatrix(
        transform.position,
        _target!,
        Vector3(0, 1, 0),
      );
    } else {
      final forward = transform.forward;
      final lookAt = transform.position + forward;
      return makeViewMatrix(
        transform.position,
        lookAt,
        Vector3(0, 1, 0),
      );
    }
  }

  /// Get the projection matrix for rendering
  Matrix4 getProjectionMatrix() {
    return makePerspectiveMatrix(
      radians(fov),
      aspectRatio,
      near,
      far,
    );
  }

  /// Get current camera mode
  CameraMode get mode => _mode;

  /// Set camera mode
  void setMode(CameraMode newMode) {
    _mode = newMode;
  }

  /// Update camera to follow aircraft
  ///
  /// Parameters:
  /// - aircraftTransform: The aircraft's current transform
  /// - speed: Current speed (affects FOV and shake)
  /// - dt: Delta time for smooth interpolation
  void followAircraft(Transform3d aircraftTransform, double speed, double dt) {
    _currentSpeed = speed;

    // Adjust FOV based on speed (wider FOV at high speed)
    final speedFactor = (speed / 500.0).clamp(0.0, 1.0);
    final targetFov = baseFov + (maxFov - baseFov) * speedFactor;
    fov = fov + (targetFov - fov) * dt * 3.0;

    // Calculate shake intensity based on speed
    _shakeIntensity = speedFactor * _maxShake;

    switch (_mode) {
      case CameraMode.thirdPerson:
        _updateThirdPerson(aircraftTransform, dt);
        break;
      case CameraMode.cockpit:
        _updateCockpit(aircraftTransform, dt);
        break;
      case CameraMode.chase:
        _updateChase(aircraftTransform, dt);
        break;
      case CameraMode.cinematic:
        _updateCinematic(aircraftTransform, dt);
        break;
    }

    // Apply camera shake at high speeds
    if (_shakeIntensity > 0.01) {
      _applyShake(dt);
    }
  }

  /// Third person camera - behind and above aircraft
  void _updateThirdPerson(Transform3d aircraft, double dt) {
    // Get aircraft's forward vector
    final aircraftForward = aircraft.forward;

    // Calculate desired position behind aircraft
    final offsetBack = aircraftForward * -_followDistance;
    final offsetUp = Vector3(0, _followHeight, 0);

    // Add slight offset based on aircraft roll for dynamic feel
    final rollOffset = aircraft.right * (aircraft.rotation.z / 45.0);

    final desiredPosition = aircraft.position + offsetBack + offsetUp + rollOffset;

    // Smooth interpolation to desired position
    final lerpFactor = math.min(1.0, _positionLerpSpeed * dt * (1.0 - _followLag));
    transform.position = Vector3(
      transform.position.x + (desiredPosition.x - transform.position.x) * lerpFactor,
      transform.position.y + (desiredPosition.y - transform.position.y) * lerpFactor,
      transform.position.z + (desiredPosition.z - transform.position.z) * lerpFactor,
    );

    // Look at a point slightly ahead of the aircraft
    final lookAhead = aircraftForward * 5.0;
    _target = aircraft.position + lookAhead + Vector3(0, 1, 0);
  }

  /// Cockpit camera - inside the aircraft looking forward
  void _updateCockpit(Transform3d aircraft, double dt) {
    // Position camera at aircraft position with slight offset up and forward
    final cockpitOffset = aircraft.forward * 1.0 + Vector3(0, 0.5, 0);
    transform.position = aircraft.position + cockpitOffset;

    // Look in the direction the aircraft is facing
    _target = aircraft.position + aircraft.forward * 100.0;

    // Match aircraft rotation for immersion
    transform.rotation = aircraft.rotation.clone();
  }

  /// Chase camera - dynamic following that swings wider in turns
  void _updateChase(Transform3d aircraft, double dt) {
    final aircraftForward = aircraft.forward;

    // Dynamic distance based on speed
    final dynamicDistance = _followDistance * (1.0 + _currentSpeed / 500.0);

    // Add lateral offset based on yaw rate (simulated by roll)
    final lateralOffset = aircraft.right * (aircraft.rotation.z / 30.0) * 3.0;

    final desiredPosition = aircraft.position
        - aircraftForward * dynamicDistance
        + Vector3(0, _followHeight * 1.2, 0)
        + lateralOffset;

    // Faster interpolation for chase camera
    final lerpFactor = math.min(1.0, _positionLerpSpeed * 1.5 * dt);
    transform.position = Vector3(
      transform.position.x + (desiredPosition.x - transform.position.x) * lerpFactor,
      transform.position.y + (desiredPosition.y - transform.position.y) * lerpFactor,
      transform.position.z + (desiredPosition.z - transform.position.z) * lerpFactor,
    );

    _target = aircraft.position + Vector3(0, 0.5, 0);
  }

  /// Cinematic camera - smooth sweeping movements
  void _updateCinematic(Transform3d aircraft, double dt) {
    // Orbit slowly around aircraft
    final time = DateTime.now().millisecondsSinceEpoch / 10000.0;
    final orbitAngle = time * 0.5; // Slow orbit

    final orbitDistance = _followDistance * 1.5;
    final orbitX = math.sin(orbitAngle) * orbitDistance;
    final orbitZ = math.cos(orbitAngle) * orbitDistance;

    final desiredPosition = Vector3(
      aircraft.position.x + orbitX,
      aircraft.position.y + _followHeight * 2.0,
      aircraft.position.z + orbitZ,
    );

    // Very smooth interpolation
    final lerpFactor = math.min(1.0, _positionLerpSpeed * 0.5 * dt);
    transform.position = Vector3(
      transform.position.x + (desiredPosition.x - transform.position.x) * lerpFactor,
      transform.position.y + (desiredPosition.y - transform.position.y) * lerpFactor,
      transform.position.z + (desiredPosition.z - transform.position.z) * lerpFactor,
    );

    _target = aircraft.position;
  }

  /// Apply camera shake effect
  /// GUARDRAIL: Uses reusable Random instance to avoid GC pressure
  void _applyShake(double dt) {
    final shakeX = (_shakeRandom.nextDouble() - 0.5) * _shakeIntensity;
    final shakeY = (_shakeRandom.nextDouble() - 0.5) * _shakeIntensity;
    final shakeZ = (_shakeRandom.nextDouble() - 0.5) * _shakeIntensity * 0.5;

    transform.position.x += shakeX;
    transform.position.y += shakeY;
    transform.position.z += shakeZ;
  }

  /// Set follow distance
  void setFollowDistance(double distance) {
    _followDistance = distance.clamp(5.0, 30.0);
  }

  /// Set follow height
  void setFollowHeight(double height) {
    _followHeight = height.clamp(1.0, 15.0);
  }

  /// Set follow lag (0 = instant, 0.9 = very laggy)
  void setFollowLag(double lag) {
    _followLag = lag.clamp(0.0, 0.9);
  }

  /// Get current speed (for HUD display)
  double get currentSpeed => _currentSpeed;

  /// Get position
  Vector3 get position => transform.position;
}
