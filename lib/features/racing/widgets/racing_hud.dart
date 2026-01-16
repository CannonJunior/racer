import 'package:flutter/material.dart';
import '../racing_state.dart';

/// Racing HUD overlay showing speed, position, lap info, and more
class RacingHUD extends StatelessWidget {
  final RacingState state;
  final VoidCallback? onPause;
  final VoidCallback? onResume;

  const RacingHUD({
    super.key,
    required this.state,
    this.onPause,
    this.onResume,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Speed and Position (bottom left)
        Positioned(
          left: 20,
          bottom: 20,
          child: _buildSpeedometer(),
        ),

        // Lap and Position (top right)
        Positioned(
          right: 20,
          top: 20,
          child: _buildRaceInfo(),
        ),

        // Nitro bar (bottom center)
        Positioned(
          left: 0,
          right: 0,
          bottom: 20,
          child: Center(child: _buildNitroBar()),
        ),

        // Countdown overlay
        if (state.phase == RacePhase.countdown)
          _buildCountdown(),

        // Pause overlay
        if (state.phase == RacePhase.paused)
          _buildPauseOverlay(),

        // Finish overlay
        if (state.phase == RacePhase.finished)
          _buildFinishOverlay(),

        // Mini-map (top left)
        Positioned(
          left: 20,
          top: 20,
          child: _buildMiniMap(),
        ),
      ],
    );
  }

  Widget _buildSpeedometer() {
    final speed = state.playerVehicle?.currentSpeed.round() ?? 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Speed
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                speed.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'monospace',
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 8, left: 4),
                child: Text(
                  'MPH',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),

          // Gear indicator (placeholder)
          const SizedBox(height: 8),
          Row(
            children: [
              _buildGearIndicator('R', false),
              _buildGearIndicator('N', false),
              _buildGearIndicator('D', true),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGearIndicator(String gear, bool active) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: active ? Colors.red : Colors.transparent,
        border: Border.all(
          color: active ? Colors.red : Colors.white30,
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        gear,
        style: TextStyle(
          color: active ? Colors.white : Colors.white30,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildRaceInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Position
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${state.playerPosition}',
                style: const TextStyle(
                  color: Colors.amber,
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                _getPositionSuffix(state.playerPosition),
                style: const TextStyle(
                  color: Colors.amber,
                  fontSize: 18,
                ),
              ),
              Text(
                ' / ${state.allVehicles.length}',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 24,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // Lap
          Text(
            'LAP ${state.playerLap} / ${state.totalLaps}',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
            ),
          ),

          const SizedBox(height: 8),

          // Time
          Text(
            _formatTime(state.raceTime),
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 16,
              fontFamily: 'monospace',
            ),
          ),

          // Best lap
          if (state.bestLapTime != null) ...[
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.timer, color: Colors.green, size: 16),
                const SizedBox(width: 4),
                Text(
                  _formatTime(state.bestLapTime!),
                  style: const TextStyle(
                    color: Colors.green,
                    fontSize: 14,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNitroBar() {
    final nitro = state.playerVehicle?.nitroCharge ?? 0;
    final isActive = state.playerVehicle?.isNitroActive ?? false;

    return Container(
      width: 200,
      height: 20,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isActive ? Colors.cyan : Colors.white30,
          width: 2,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Stack(
          children: [
            // Background
            Container(
              color: Colors.black45,
            ),

            // Fill
            FractionallySizedBox(
              widthFactor: nitro / 100,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isActive
                        ? [Colors.cyan, Colors.blue]
                        : [Colors.blue.shade700, Colors.blue.shade900],
                  ),
                ),
              ),
            ),

            // Label
            Center(
              child: Text(
                'NITRO',
                style: TextStyle(
                  color: isActive ? Colors.white : Colors.white60,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniMap() {
    return Container(
      width: 150,
      height: 150,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white30),
      ),
      child: CustomPaint(
        painter: _MiniMapPainter(state),
      ),
    );
  }

  Widget _buildCountdown() {
    final count = state.countdownTimer.ceil();

    return Center(
      child: Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.7),
          shape: BoxShape.circle,
        ),
        child: Text(
          count > 0 ? '$count' : 'GO!',
          style: TextStyle(
            color: count > 0 ? Colors.white : Colors.green,
            fontSize: 80,
            fontWeight: FontWeight.bold,
          ),
        ),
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
            const SizedBox(height: 20),
            const Text(
              'Press ESC to resume',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFinishOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.8),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _getFinishText(state.playerPosition),
              style: TextStyle(
                color: state.playerPosition <= 3 ? Colors.amber : Colors.white,
                fontSize: 48,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Final Time: ${_formatTime(state.raceTime)}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
              ),
            ),
            if (state.bestLapTime != null) ...[
              const SizedBox(height: 10),
              Text(
                'Best Lap: ${_formatTime(state.bestLapTime!)}',
                style: const TextStyle(
                  color: Colors.green,
                  fontSize: 20,
                ),
              ),
            ],
            const SizedBox(height: 40),

            // Results table
            if (state.results != null)
              _buildResultsTable(),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsTable() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.black45,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          for (final result in state.results!.take(6))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 30,
                    child: Text(
                      '${result.position}.',
                      style: TextStyle(
                        color: result.isPlayer ? Colors.amber : Colors.white,
                        fontWeight: result.isPlayer ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 120,
                    child: Text(
                      result.vehicleName,
                      style: TextStyle(
                        color: result.isPlayer ? Colors.amber : Colors.white,
                        fontWeight: result.isPlayer ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 80,
                    child: Text(
                      result.formattedTime,
                      style: TextStyle(
                        color: result.isPlayer ? Colors.amber : Colors.white70,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _getPositionSuffix(int position) {
    if (position == 1) return 'st';
    if (position == 2) return 'nd';
    if (position == 3) return 'rd';
    return 'th';
  }

  String _getFinishText(int position) {
    if (position == 1) return 'VICTORY!';
    if (position <= 3) return 'PODIUM FINISH!';
    return 'RACE COMPLETE';
  }

  String _formatTime(double seconds) {
    final mins = (seconds / 60).floor();
    final secs = (seconds % 60).floor();
    final millis = ((seconds % 1) * 1000).floor();
    return '${mins.toString().padLeft(2, '0')}:'
           '${secs.toString().padLeft(2, '0')}.'
           '${millis.toString().padLeft(3, '0')}';
  }
}

/// Painter for the mini-map
class _MiniMapPainter extends CustomPainter {
  final RacingState state;

  _MiniMapPainter(this.state);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const scale = 0.5; // Scale factor for positions

    // Draw track outline (simple circle for now)
    final trackPaint = Paint()
      ..color = Colors.white30
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawCircle(center, 50, trackPaint);

    // Draw vehicles as dots
    for (final vehicle in state.allVehicles) {
      final isPlayer = vehicle == state.playerVehicle;

      final paint = Paint()
        ..color = isPlayer ? Colors.amber : Colors.red
        ..style = PaintingStyle.fill;

      final x = center.dx + vehicle.position.x * scale;
      final y = center.dy - vehicle.position.z * scale; // Z is forward

      canvas.drawCircle(
        Offset(x.clamp(10, size.width - 10), y.clamp(10, size.height - 10)),
        isPlayer ? 6 : 4,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MiniMapPainter oldDelegate) => true;
}
