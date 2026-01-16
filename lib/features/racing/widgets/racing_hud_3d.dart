import 'package:flutter/material.dart';
import '../game_engine_3d.dart';

/// Racing HUD overlay for 3D flight racing
class RacingHUD3D extends StatelessWidget {
  final GameState3D state;
  final String cameraMode;
  final VoidCallback onPause;
  final VoidCallback onResume;

  const RacingHUD3D({
    super.key,
    required this.state,
    required this.cameraMode,
    required this.onPause,
    required this.onResume,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Top bar - Race info
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: _buildTopBar(),
        ),

        // Left side - Speed and altitude
        Positioned(
          left: 20,
          bottom: 100,
          child: _buildFlightIndicators(),
        ),

        // Right side - Nitro gauge
        Positioned(
          right: 20,
          bottom: 200,
          child: _buildNitroGauge(),
        ),

        // Center - Countdown/notifications
        if (!state.raceStarted)
          const Center(
            child: Text(
              'READY',
              style: TextStyle(
                color: Colors.white,
                fontSize: 72,
                fontWeight: FontWeight.bold,
                shadows: [
                  Shadow(
                    blurRadius: 20,
                    color: Colors.amber,
                  ),
                ],
              ),
            ),
          ),

        // Camera mode indicator
        Positioned(
          top: 60,
          right: 20,
          child: _buildCameraModeIndicator(),
        ),

        // Pause overlay
        if (state.isPaused) _buildPauseOverlay(),
      ],
    );
  }

  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withValues(alpha: 0.8),
            Colors.transparent,
          ],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Position
          _buildInfoBox(
            label: 'POSITION',
            value: '${state.position}/${state.totalRacers}',
            color: state.position == 1 ? Colors.amber : Colors.white,
          ),

          // Lap
          _buildInfoBox(
            label: 'LAP',
            value: '${state.currentLap}/${state.totalLaps}',
            color: Colors.white,
          ),

          // Time
          _buildInfoBox(
            label: 'TIME',
            value: _formatTime(state.raceTime),
            color: Colors.cyan,
          ),

          // Best lap
          _buildInfoBox(
            label: 'BEST',
            value: state.bestLapTime == double.infinity
                ? '--:--'
                : _formatTime(state.bestLapTime),
            color: Colors.green,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBox({
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildFlightIndicators() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Speed indicator
          _buildGaugeIndicator(
            label: 'SPEED',
            value: state.speed.toInt(),
            maxValue: 500,
            unit: 'kph',
            color: _getSpeedColor(state.speed),
          ),
          const SizedBox(height: 16),

          // Altitude indicator
          _buildGaugeIndicator(
            label: 'ALTITUDE',
            value: state.altitude.toInt(),
            maxValue: 200,
            unit: 'm',
            color: _getAltitudeColor(state.altitude),
          ),
          const SizedBox(height: 16),

          // Thrust indicator
          _buildGaugeIndicator(
            label: 'THRUST',
            value: (state.flightPhysics.state.thrust * 100).toInt(),
            maxValue: 100,
            unit: '%',
            color: Colors.orange,
          ),
        ],
      ),
    );
  }

  Widget _buildGaugeIndicator({
    required String label,
    required int value,
    required int maxValue,
    required String unit,
    required Color color,
  }) {
    final percentage = (value / maxValue).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$value $unit',
              style: TextStyle(
                color: color,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Container(
          width: 120,
          height: 8,
          decoration: BoxDecoration(
            color: Colors.white12,
            borderRadius: BorderRadius.circular(4),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: percentage,
            child: Container(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.5),
                    blurRadius: 8,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNitroGauge() {
    final nitro = state.nitroPercent / 100;
    final isActive = state.isNitroActive;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isActive ? Colors.cyan : Colors.white24,
          width: isActive ? 2 : 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.local_fire_department,
                color: isActive ? Colors.cyan : Colors.white54,
                size: 20,
              ),
              const SizedBox(width: 4),
              Text(
                'NITRO',
                style: TextStyle(
                  color: isActive ? Colors.cyan : Colors.white54,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Vertical nitro bar
          Container(
            width: 30,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white12,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: nitro,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        Colors.blue,
                        Colors.cyan,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: isActive
                        ? [
                            BoxShadow(
                              color: Colors.cyan.withValues(alpha: 0.8),
                              blurRadius: 15,
                            ),
                          ]
                        : null,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${state.nitroPercent.toInt()}%',
            style: TextStyle(
              color: isActive ? Colors.cyan : Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraModeIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.videocam,
            color: Colors.white54,
            size: 16,
          ),
          const SizedBox(width: 6),
          Text(
            cameraMode,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPauseOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.7),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'PAUSED',
              style: TextStyle(
                color: Colors.white,
                fontSize: 48,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: onResume,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber,
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 15),
              ),
              child: const Text(
                'RESUME',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getSpeedColor(double speed) {
    if (speed < 100) return Colors.white;
    if (speed < 200) return Colors.green;
    if (speed < 350) return Colors.orange;
    return Colors.red;
  }

  Color _getAltitudeColor(double altitude) {
    if (altitude < 10) return Colors.red; // Too low!
    if (altitude < 30) return Colors.orange;
    return Colors.green;
  }

  String _formatTime(double seconds) {
    final mins = (seconds / 60).floor();
    final secs = (seconds % 60).floor();
    final ms = ((seconds % 1) * 100).floor();
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}.${ms.toString().padLeft(2, '0')}';
  }
}
