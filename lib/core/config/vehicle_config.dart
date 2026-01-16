import 'dart:convert';
import 'package:flutter/services.dart';

/// Vehicle configuration loaded from JSON
class VehicleConfig {
  static VehicleConfig? _instance;

  late final Map<String, VehicleClass> vehicleClasses;
  late final List<StarterVehicle> starterVehicles;
  late final Map<String, UpgradeComponent> upgradeComponents;

  VehicleConfig._();

  static VehicleConfig get instance {
    if (_instance == null) {
      throw StateError('VehicleConfig not initialized. Call VehicleConfig.load() first.');
    }
    return _instance!;
  }

  static Future<VehicleConfig> load() async {
    if (_instance != null) return _instance!;

    final config = VehicleConfig._();

    final jsonString = await rootBundle.loadString('assets/config/vehicles.json');
    final json = jsonDecode(jsonString) as Map<String, dynamic>;

    // Parse vehicle classes
    config.vehicleClasses = {};
    final classesJson = json['vehicle_classes'] as Map<String, dynamic>;
    for (final entry in classesJson.entries) {
      config.vehicleClasses[entry.key] = VehicleClass.fromJson(entry.key, entry.value);
    }

    // Parse starter vehicles
    config.starterVehicles = (json['starter_vehicles'] as List)
        .map((v) => StarterVehicle.fromJson(v))
        .toList();

    // Parse upgrade components
    config.upgradeComponents = {};
    final componentsJson = json['upgrade_components'] as Map<String, dynamic>;
    for (final entry in componentsJson.entries) {
      config.upgradeComponents[entry.key] = UpgradeComponent.fromJson(entry.key, entry.value);
    }

    _instance = config;
    return config;
  }

  /// Get a vehicle class by ID
  VehicleClass? getClass(String classId) => vehicleClasses[classId];

  /// Get upgrade component by ID
  UpgradeComponent? getComponent(String componentId) => upgradeComponents[componentId];

  /// Get all available classes for a given rep level
  List<VehicleClass> getAvailableClasses(int repLevel) {
    return vehicleClasses.values
        .where((vc) => vc.isUnlocked(repLevel: repLevel))
        .toList();
  }
}

class VehicleClass {
  final String id;
  final String displayName;
  final String description;
  final StatRange speedRange;
  final StatRange accelerationRange;
  final StatRange handlingRange;
  final StatRange brakingRange;
  final StatRange durabilityRange;
  final PriceRange priceRange;
  final UnlockRequirement? unlockRequirement;

  VehicleClass({
    required this.id,
    required this.displayName,
    required this.description,
    required this.speedRange,
    required this.accelerationRange,
    required this.handlingRange,
    required this.brakingRange,
    required this.durabilityRange,
    required this.priceRange,
    this.unlockRequirement,
  });

  factory VehicleClass.fromJson(String id, Map<String, dynamic> json) {
    return VehicleClass(
      id: id,
      displayName: json['display_name'] as String,
      description: json['description'] as String,
      speedRange: StatRange.fromJson(json['speed_range']),
      accelerationRange: StatRange.fromJson(json['acceleration_range']),
      handlingRange: StatRange.fromJson(json['handling_range']),
      brakingRange: StatRange.fromJson(json['braking_range']),
      durabilityRange: StatRange.fromJson(json['durability_range']),
      priceRange: PriceRange.fromJson(json['price_range']),
      unlockRequirement: json['unlock_requirement'] != null
          ? UnlockRequirement.fromJson(json['unlock_requirement'])
          : null,
    );
  }

  bool isUnlocked({int repLevel = 0, int season = 0}) {
    if (unlockRequirement == null) return true;
    return unlockRequirement!.isMet(repLevel: repLevel, season: season);
  }
}

class StatRange {
  final int min;
  final int max;

  StatRange({required this.min, required this.max});

  factory StatRange.fromJson(List<dynamic> json) {
    return StatRange(
      min: json[0] as int,
      max: json[1] as int,
    );
  }

  int get average => (min + max) ~/ 2;
}

class PriceRange {
  final int min;
  final int max;

  PriceRange({required this.min, required this.max});

  factory PriceRange.fromJson(List<dynamic> json) {
    return PriceRange(
      min: json[0] as int,
      max: json[1] as int,
    );
  }
}

class UnlockRequirement {
  final int? repLevel;
  final int? season;
  final String? achievementId;

  UnlockRequirement({this.repLevel, this.season, this.achievementId});

  factory UnlockRequirement.fromJson(Map<String, dynamic> json) {
    return UnlockRequirement(
      repLevel: json['rep_level'] as int?,
      season: json['season'] as int?,
      achievementId: json['achievement'] as String?,
    );
  }

  bool isMet({int repLevel = 0, int season = 0, Set<String>? achievements}) {
    if (this.repLevel != null && repLevel < this.repLevel!) return false;
    if (this.season != null && season < this.season!) return false;
    if (achievementId != null && !(achievements?.contains(achievementId) ?? false)) {
      return false;
    }
    return true;
  }
}

class StarterVehicle {
  final String id;
  final String name;
  final String vehicleClass;
  final VehicleStats stats;
  final String colorPrimary;
  final String colorSecondary;

  StarterVehicle({
    required this.id,
    required this.name,
    required this.vehicleClass,
    required this.stats,
    required this.colorPrimary,
    required this.colorSecondary,
  });

  factory StarterVehicle.fromJson(Map<String, dynamic> json) {
    return StarterVehicle(
      id: json['id'] as String,
      name: json['name'] as String,
      vehicleClass: json['class'] as String,
      stats: VehicleStats.fromJson(json['stats']),
      colorPrimary: json['color_primary'] as String,
      colorSecondary: json['color_secondary'] as String,
    );
  }
}

class VehicleStats {
  final int speed;
  final int acceleration;
  final int handling;
  final int braking;
  final int durability;

  VehicleStats({
    required this.speed,
    required this.acceleration,
    required this.handling,
    required this.braking,
    required this.durability,
  });

  factory VehicleStats.fromJson(Map<String, dynamic> json) {
    return VehicleStats(
      speed: json['speed'] as int,
      acceleration: json['acceleration'] as int,
      handling: json['handling'] as int,
      braking: json['braking'] as int,
      durability: json['durability'] as int,
    );
  }

  /// Calculate overall rating (weighted average)
  double get overallRating {
    return (speed * 0.25 + acceleration * 0.2 + handling * 0.25 +
            braking * 0.15 + durability * 0.15);
  }

  /// Apply upgrade multipliers
  VehicleStats withUpgrades(Map<String, double> multipliers) {
    return VehicleStats(
      speed: (speed * (multipliers['speed'] ?? 1.0)).round(),
      acceleration: (acceleration * (multipliers['acceleration'] ?? 1.0)).round(),
      handling: (handling * (multipliers['handling'] ?? 1.0)).round(),
      braking: (braking * (multipliers['braking'] ?? 1.0)).round(),
      durability: (durability * (multipliers['durability'] ?? 1.0)).round(),
    );
  }
}

class UpgradeComponent {
  final String id;
  final String displayName;
  final List<String> affects;
  final Map<String, UpgradeTier> tiers;

  UpgradeComponent({
    required this.id,
    required this.displayName,
    required this.affects,
    required this.tiers,
  });

  factory UpgradeComponent.fromJson(String id, Map<String, dynamic> json) {
    final tiersJson = json['tiers'] as Map<String, dynamic>;
    final tiers = <String, UpgradeTier>{};
    for (final entry in tiersJson.entries) {
      tiers[entry.key] = UpgradeTier.fromJson(entry.key, entry.value);
    }

    return UpgradeComponent(
      id: id,
      displayName: json['display_name'] as String,
      affects: (json['affects'] as List).cast<String>(),
      tiers: tiers,
    );
  }

  /// Get the next tier after the current one
  String? getNextTier(String currentTier) {
    final tierKeys = tiers.keys.toList();
    final currentIndex = tierKeys.indexOf(currentTier);
    if (currentIndex < 0 || currentIndex >= tierKeys.length - 1) return null;
    return tierKeys[currentIndex + 1];
  }

  /// Get upgrade cost from current to next tier
  int? getUpgradeCost(String currentTier) {
    final nextTier = getNextTier(currentTier);
    if (nextTier == null) return null;
    return tiers[nextTier]?.cost;
  }
}

class UpgradeTier {
  final String id;
  final double multiplier;
  final int cost;

  UpgradeTier({
    required this.id,
    required this.multiplier,
    required this.cost,
  });

  factory UpgradeTier.fromJson(String id, Map<String, dynamic> json) {
    return UpgradeTier(
      id: id,
      multiplier: (json['multiplier'] as num).toDouble(),
      cost: json['cost'] as int,
    );
  }
}
