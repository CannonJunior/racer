import 'package:vector_math/vector_math.dart';
import '../../core/config/vehicle_config.dart';

/// Represents a vehicle in the game with its state and physics properties
class Vehicle {
  final String id;
  final String name;
  final String vehicleClass;
  final VehicleStats baseStats;
  final Map<String, String> upgrades; // componentId -> tierId

  // Visual properties
  String colorPrimary;
  String colorSecondary;
  String? liveryId;
  String? decalId;

  // Runtime state (not persisted)
  Vector3 position = Vector3.zero();
  Vector3 velocity = Vector3.zero();
  double rotation = 0.0; // Y-axis rotation in radians
  double steeringAngle = 0.0;
  double currentSpeed = 0.0;
  double nitroCharge = 100.0;
  bool isNitroActive = false;
  bool isDrifting = false;
  double driftAngle = 0.0;
  double damage = 0.0;

  // Race state
  int currentLap = 0;
  int currentCheckpoint = 0;
  double lapTime = 0.0;
  double totalTime = 0.0;
  int position_in_race = 0;

  Vehicle({
    required this.id,
    required this.name,
    required this.vehicleClass,
    required this.baseStats,
    Map<String, String>? upgrades,
    this.colorPrimary = '#E53935',
    this.colorSecondary = '#FFFFFF',
    this.liveryId,
    this.decalId,
  }) : upgrades = upgrades ?? _defaultUpgrades();

  static Map<String, String> _defaultUpgrades() {
    return {
      'engine': 'stock',
      'transmission': 'stock',
      'suspension': 'stock',
      'brakes': 'stock',
      'aero': 'none',
      'tires': 'street',
      'nitro': 'basic',
    };
  }

  /// Create from starter vehicle config
  factory Vehicle.fromStarter(StarterVehicle starter) {
    return Vehicle(
      id: '${starter.id}_${DateTime.now().millisecondsSinceEpoch}',
      name: starter.name,
      vehicleClass: starter.vehicleClass,
      baseStats: starter.stats,
      colorPrimary: starter.colorPrimary,
      colorSecondary: starter.colorSecondary,
    );
  }

  /// Get effective stats with upgrades applied
  VehicleStats get effectiveStats {
    final multipliers = <String, double>{};
    final vehicleConfig = VehicleConfig.instance;

    for (final entry in upgrades.entries) {
      final component = vehicleConfig.getComponent(entry.key);
      if (component == null) continue;

      final tier = component.tiers[entry.value];
      if (tier == null) continue;

      for (final stat in component.affects) {
        multipliers[stat] = (multipliers[stat] ?? 1.0) * tier.multiplier;
      }
    }

    return baseStats.withUpgrades(multipliers);
  }

  /// Calculate physics-ready values from stats (0-100 scale to actual values)
  double get maxSpeed => 100 + (effectiveStats.speed * 2.5); // 100-350 range
  double get accelerationForce => 20 + (effectiveStats.acceleration * 0.5); // 20-70 range
  double get handlingFactor => 0.5 + (effectiveStats.handling * 0.01); // 0.5-1.5 range
  double get brakingForce => 40 + (effectiveStats.braking * 0.6); // 40-100 range
  double get durabilityFactor => 0.5 + (effectiveStats.durability * 0.01); // 0.5-1.5 range

  /// Get total value of the vehicle (base + upgrades)
  int get totalValue {
    int value = _getBasePrice();
    final vehicleConfig = VehicleConfig.instance;

    for (final entry in upgrades.entries) {
      final component = vehicleConfig.getComponent(entry.key);
      if (component == null) continue;

      final tier = component.tiers[entry.value];
      if (tier != null) {
        value += tier.cost;
      }
    }

    return value;
  }

  int _getBasePrice() {
    final vehicleConfig = VehicleConfig.instance;
    final vClass = vehicleConfig.getClass(vehicleClass);
    if (vClass == null) return 25000;
    return (vClass.priceRange.min + vClass.priceRange.max) ~/ 2;
  }

  /// Reset race state for a new race
  void resetRaceState() {
    currentLap = 0;
    currentCheckpoint = 0;
    lapTime = 0.0;
    totalTime = 0.0;
    position_in_race = 0;
    velocity = Vector3.zero();
    currentSpeed = 0.0;
    nitroCharge = 100.0;
    isNitroActive = false;
    isDrifting = false;
    driftAngle = 0.0;
    damage = 0.0;
  }

  /// Apply damage (reduced by durability)
  void applyDamage(double amount) {
    damage += amount / durabilityFactor;
    damage = damage.clamp(0.0, 100.0);
  }

  /// Check if vehicle is totaled
  bool get isTotaled => damage >= 100.0;

  /// Get damage effect on performance (0.0-1.0, 1.0 = no effect)
  double get damagePerformanceFactor {
    if (damage < 25) return 1.0;
    if (damage < 50) return 0.95;
    if (damage < 75) return 0.85;
    return 0.7;
  }

  /// Serialize for saving
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'vehicleClass': vehicleClass,
      'baseStats': {
        'speed': baseStats.speed,
        'acceleration': baseStats.acceleration,
        'handling': baseStats.handling,
        'braking': baseStats.braking,
        'durability': baseStats.durability,
      },
      'upgrades': upgrades,
      'colorPrimary': colorPrimary,
      'colorSecondary': colorSecondary,
      'liveryId': liveryId,
      'decalId': decalId,
    };
  }

  /// Deserialize from saved data
  factory Vehicle.fromJson(Map<String, dynamic> json) {
    return Vehicle(
      id: json['id'] as String,
      name: json['name'] as String,
      vehicleClass: json['vehicleClass'] as String,
      baseStats: VehicleStats.fromJson(json['baseStats']),
      upgrades: Map<String, String>.from(json['upgrades']),
      colorPrimary: json['colorPrimary'] as String,
      colorSecondary: json['colorSecondary'] as String,
      liveryId: json['liveryId'] as String?,
      decalId: json['decalId'] as String?,
    );
  }
}
