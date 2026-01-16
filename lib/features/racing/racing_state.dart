import 'package:vector_math/vector_math.dart';
import '../../data/models/vehicle.dart';

/// Centralized game state for racing
/// All mutable race state is held here for predictable state management
class RacingState {
  // Race configuration
  String trackId = '';
  int totalLaps = 3;
  int totalRacers = 6;

  // GUARDRAIL: Maximum limits to prevent unbounded memory growth
  static const int maxLapTimesStored = 100;
  static const int maxCheckpoints = 200;
  static const int maxAIVehicles = 20;

  // Race phase
  RacePhase phase = RacePhase.preRace;
  double countdownTimer = 3.0;

  // Player vehicle
  Vehicle? playerVehicle;

  // AI vehicles
  List<Vehicle> _aiVehicles = [];

  // GUARDRAIL: AI vehicles with bounds checking
  List<Vehicle> get aiVehicles => _aiVehicles;
  set aiVehicles(List<Vehicle> vehicles) {
    if (vehicles.length > maxAIVehicles) {
      print('WARNING: AI vehicle count (${vehicles.length}) exceeds limit ($maxAIVehicles), truncating');
      _aiVehicles = vehicles.take(maxAIVehicles).toList();
    } else {
      _aiVehicles = vehicles;
    }
  }

  // All vehicles (player + AI) sorted by position
  List<Vehicle> get allVehicles {
    final vehicles = <Vehicle>[];
    if (playerVehicle != null) vehicles.add(playerVehicle!);
    vehicles.addAll(_aiVehicles);
    return vehicles;
  }

  // Race timing
  double raceTime = 0.0;
  List<double> _lapTimes = [];
  double? bestLapTime;

  // GUARDRAIL: Lap times with bounds checking
  List<double> get lapTimes => _lapTimes;
  set lapTimes(List<double> times) {
    if (times.length > maxLapTimesStored) {
      print('WARNING: Lap times (${times.length}) exceeds limit ($maxLapTimesStored), keeping most recent');
      _lapTimes = times.skip(times.length - maxLapTimesStored).toList();
    } else {
      _lapTimes = times;
    }
  }

  // Track state
  List<Checkpoint> _checkpoints = [];

  // GUARDRAIL: Checkpoints with bounds checking
  List<Checkpoint> get checkpoints => _checkpoints;
  set checkpoints(List<Checkpoint> cps) {
    if (cps.length > maxCheckpoints) {
      print('WARNING: Checkpoint count (${cps.length}) exceeds limit ($maxCheckpoints), truncating');
      _checkpoints = cps.take(maxCheckpoints).toList();
    } else {
      _checkpoints = cps;
    }
  }
  Vector3 finishLinePosition = Vector3.zero();

  // Camera state
  CameraMode cameraMode = CameraMode.chase;
  Vector3 cameraPosition = Vector3(0, 5, -10);
  Vector3 cameraTarget = Vector3.zero();
  double cameraFov = 60.0;

  // Input state (raw input values)
  double throttleInput = 0.0; // 0.0 to 1.0
  double brakeInput = 0.0;    // 0.0 to 1.0
  double steeringInput = 0.0; // -1.0 to 1.0
  bool nitroInput = false;

  // Race results
  List<RaceResult>? results;

  /// Reset state for a new race
  void reset() {
    phase = RacePhase.preRace;
    countdownTimer = 3.0;
    raceTime = 0.0;
    _lapTimes = []; // Use private variable directly for efficiency
    bestLapTime = null;
    results = null;

    playerVehicle?.resetRaceState();
    for (final vehicle in _aiVehicles) {
      vehicle.resetRaceState();
    }
  }

  /// Start the countdown
  void startCountdown() {
    phase = RacePhase.countdown;
    countdownTimer = 3.0;
  }

  /// Start the race
  void startRace() {
    phase = RacePhase.racing;
    raceTime = 0.0;
  }

  /// Finish the race
  void finishRace() {
    phase = RacePhase.finished;
    _calculateResults();
  }

  /// Pause the race
  void pauseRace() {
    if (phase == RacePhase.racing) {
      phase = RacePhase.paused;
    }
  }

  /// Resume from pause
  void resumeRace() {
    if (phase == RacePhase.paused) {
      phase = RacePhase.racing;
    }
  }

  /// Update race positions based on progress
  void updatePositions() {
    final vehicles = allVehicles;

    // Sort by lap, then checkpoint, then distance to next checkpoint
    vehicles.sort((a, b) {
      if (a.currentLap != b.currentLap) {
        return b.currentLap.compareTo(a.currentLap);
      }
      if (a.currentCheckpoint != b.currentCheckpoint) {
        return b.currentCheckpoint.compareTo(a.currentCheckpoint);
      }
      // Closer to next checkpoint = better position
      return a.totalTime.compareTo(b.totalTime);
    });

    // Assign positions
    for (int i = 0; i < vehicles.length; i++) {
      vehicles[i].position_in_race = i + 1;
    }
  }

  /// Record a completed lap
  void recordLap(Vehicle vehicle, double lapTime) {
    if (vehicle == playerVehicle) {
      // GUARDRAIL: Validate lap time before recording
      if (lapTime.isNaN || lapTime.isInfinite || lapTime < 0) {
        print('WARNING: Invalid lap time ($lapTime), not recording');
      } else {
        // GUARDRAIL: Enforce lap times limit
        if (_lapTimes.length >= maxLapTimesStored) {
          _lapTimes.removeAt(0); // Remove oldest
        }
        _lapTimes.add(lapTime);

        if (bestLapTime == null || lapTime < bestLapTime!) {
          bestLapTime = lapTime;
        }
      }
    }
    vehicle.currentLap++;
    vehicle.lapTime = 0.0;
  }

  /// Check if race is complete for a vehicle
  bool isRaceComplete(Vehicle vehicle) {
    return vehicle.currentLap >= totalLaps;
  }

  void _calculateResults() {
    final vehicles = allVehicles;
    vehicles.sort((a, b) => a.totalTime.compareTo(b.totalTime));

    results = vehicles.asMap().entries.map((entry) {
      return RaceResult(
        position: entry.key + 1,
        vehicleId: entry.value.id,
        vehicleName: entry.value.name,
        totalTime: entry.value.totalTime,
        bestLap: entry.value == playerVehicle ? bestLapTime : null,
        isPlayer: entry.value == playerVehicle,
      );
    }).toList();
  }

  /// Get current player position (1-indexed)
  int get playerPosition => playerVehicle?.position_in_race ?? 0;

  /// Get current player lap (1-indexed for display)
  int get playerLap => (playerVehicle?.currentLap ?? 0) + 1;

  /// Check if player has finished
  bool get playerFinished =>
      playerVehicle != null && isRaceComplete(playerVehicle!);
}

/// Race phases
enum RacePhase {
  preRace,    // Setting up, loading
  countdown,  // 3-2-1 countdown
  racing,     // Active racing
  paused,     // Paused
  finished,   // Race complete
}

/// Camera modes
enum CameraMode {
  chase,      // Behind the car
  hood,       // Dashboard view
  helicopter, // Aerial view
  trackside,  // Fixed cameras
  freeCam,    // User controlled
}

/// Checkpoint on the track
class Checkpoint {
  final int index;
  final Vector3 position;
  final double width;
  final Vector3 direction;

  Checkpoint({
    required this.index,
    required this.position,
    required this.width,
    Vector3? direction,
  }) : direction = direction ?? Vector3(0, 0, 1);

  /// Check if a position has passed this checkpoint
  bool hasPassed(Vector3 vehiclePosition, Vector3 previousPosition) {
    // Simple check: did we cross the checkpoint plane?
    final toCheckpoint = position - previousPosition;
    final movement = vehiclePosition - previousPosition;

    // Project movement onto checkpoint direction
    final dot1 = toCheckpoint.dot(direction);
    final dot2 = movement.dot(direction);

    // If we moved past the checkpoint plane
    if (dot1 > 0 && dot2 > dot1) {
      // Check if within width
      final perpDistance = (vehiclePosition - position).length;
      return perpDistance < width;
    }
    return false;
  }
}

/// Race result for a single vehicle
class RaceResult {
  final int position;
  final String vehicleId;
  final String vehicleName;
  final double totalTime;
  final double? bestLap;
  final bool isPlayer;

  RaceResult({
    required this.position,
    required this.vehicleId,
    required this.vehicleName,
    required this.totalTime,
    this.bestLap,
    required this.isPlayer,
  });

  /// Format total time as MM:SS.mmm
  String get formattedTime {
    final minutes = (totalTime / 60).floor();
    final seconds = (totalTime % 60).floor();
    final millis = ((totalTime % 1) * 1000).floor();
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}.${millis.toString().padLeft(3, '0')}';
  }

  /// Format best lap time
  String? get formattedBestLap {
    if (bestLap == null) return null;
    final minutes = (bestLap! / 60).floor();
    final seconds = (bestLap! % 60).floor();
    final millis = ((bestLap! % 1) * 1000).floor();
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}.${millis.toString().padLeft(3, '0')}';
  }
}
