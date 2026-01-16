import 'dart:math' as math;
import 'package:vector_math/vector_math.dart';

/// Transform3d - Represents position, rotation, and scale in 3D space
///
/// Supports full 6-DOF (six degrees of freedom) for aircraft movement:
/// - Position: x, y, z
/// - Rotation: pitch, yaw, roll (all in degrees)
class Transform3d {
  /// Position in 3D space (x, y, z)
  Vector3 position;

  /// Rotation in degrees (pitch, yaw, roll)
  /// - pitch (x): rotation around X-axis (nose up/down)
  /// - yaw (y): rotation around Y-axis (turning left/right)
  /// - roll (z): rotation around Z-axis (banking)
  Vector3 rotation;

  /// Scale factor (x, y, z)
  Vector3 scale;

  Transform3d({
    Vector3? position,
    Vector3? rotation,
    Vector3? scale,
  })  : position = position ?? Vector3.zero(),
        rotation = rotation ?? Vector3.zero(),
        scale = scale ?? Vector3(1, 1, 1);

  /// Convert this transform into a 4x4 transformation matrix
  ///
  /// Matrix order: Scale -> Rotate -> Translate
  Matrix4 toMatrix() {
    final matrix = Matrix4.identity();

    // Apply translation
    matrix.translate(position.x, position.y, position.z);

    // Apply rotation (yaw -> pitch -> roll order for aircraft)
    final yawRad = radians(rotation.y);
    final pitchRad = radians(rotation.x);
    final rollRad = radians(rotation.z);

    matrix.rotateY(yawRad);
    matrix.rotateX(pitchRad);
    matrix.rotateZ(rollRad);

    // Apply scale
    matrix.scale(scale.x, scale.y, scale.z);

    return matrix;
  }

  /// Get forward direction vector (where this transform is facing)
  /// For aircraft: forward is the direction the nose points
  Vector3 get forward {
    final yawRad = radians(rotation.y);
    final pitchRad = radians(rotation.x);

    return Vector3(
      -math.sin(yawRad) * math.cos(pitchRad),
      math.sin(pitchRad),
      -math.cos(yawRad) * math.cos(pitchRad),
    ).normalized();
  }

  /// Get right direction vector (aircraft's right wing direction)
  Vector3 get right {
    final yawRad = radians(rotation.y);
    final rollRad = radians(rotation.z);

    // Base right vector
    final baseRight = Vector3(
      math.cos(yawRad),
      0,
      -math.sin(yawRad),
    );

    // Apply roll rotation
    if (rollRad != 0) {
      final rollMatrix = Matrix4.identity()..rotateZ(rollRad);
      return rollMatrix.transformed3(baseRight).normalized();
    }

    return baseRight.normalized();
  }

  /// Get up direction vector (aircraft's top direction)
  Vector3 get up {
    return right.cross(forward).normalized();
  }

  /// Translate by a delta vector
  void translate(Vector3 delta) {
    position += delta;
  }

  /// Rotate by delta angles (in degrees)
  void rotate(Vector3 deltaRotation) {
    rotation += deltaRotation;
    normalizeRotation();
  }

  /// Keep angles in -180 to 180 range
  void normalizeRotation() {
    rotation.x = _normalizeAngle(rotation.x);
    rotation.y = _normalizeAngle(rotation.y);
    rotation.z = _normalizeAngle(rotation.z);
  }

  /// Normalize angle to -180 to 180 range
  /// Uses modulo arithmetic instead of while loops to prevent infinite loops
  /// when angle is NaN or Infinity
  double _normalizeAngle(double angle) {
    // GUARDRAIL: Protect against NaN and Infinity which cause infinite loops
    if (angle.isNaN || angle.isInfinite) {
      // Log the issue and return a safe default
      print('WARNING: Invalid angle detected (${angle}), resetting to 0');
      return 0.0;
    }

    // Use modulo arithmetic instead of while loops - O(1) instead of O(n)
    // This is mathematically equivalent but cannot infinite loop
    angle = angle % 360;
    if (angle > 180) {
      angle -= 360;
    } else if (angle < -180) {
      angle += 360;
    }
    return angle;
  }

  /// Clone this transform
  Transform3d clone() {
    return Transform3d(
      position: Vector3.copy(position),
      rotation: Vector3.copy(rotation),
      scale: Vector3.copy(scale),
    );
  }

  /// Linearly interpolate between this transform and another
  Transform3d lerp(Transform3d other, double t) {
    return Transform3d(
      position: position * (1 - t) + other.position * t,
      rotation: rotation * (1 - t) + other.rotation * t,
      scale: scale * (1 - t) + other.scale * t,
    );
  }

  @override
  String toString() {
    return 'Transform3d(pos: $position, rot: $rotation, scale: $scale)';
  }
}
