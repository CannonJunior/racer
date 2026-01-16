import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../data/models/vehicle.dart';
import '../features/racing/racing_state.dart';

/// Game renderer using Flutter's CustomPainter
/// Provides pseudo-3D racing view similar to classic arcade racers
class GameRenderer extends CustomPainter {
  final RacingState state;
  final Size screenSize;

  // Camera settings
  final double cameraHeight = 1000;
  final double cameraDepth = 0.84;
  final double roadWidth = 2000;
  final int drawDistance = 300;

  GameRenderer({
    required this.state,
    required this.screenSize,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Draw sky gradient
    _drawSky(canvas, size);

    // Draw road with perspective
    _drawRoad(canvas, size);

    // Draw vehicles
    _drawVehicles(canvas, size);

    // Draw speed effects
    if (state.playerVehicle != null) {
      _drawSpeedEffects(canvas, size, state.playerVehicle!.currentSpeed);
    }
  }

  void _drawSky(Canvas canvas, Size size) {
    final skyGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        const Color(0xFF1a1a2e),
        const Color(0xFF2d3a54),
        const Color(0xFF4a6fa5),
      ],
    ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.5));

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height * 0.5),
      Paint()..shader = skyGradient,
    );

    // Horizon line glow
    final horizonPaint = Paint()
      ..color = const Color(0xFFFF6B35).withAlpha(100)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);

    canvas.drawLine(
      Offset(0, size.height * 0.5),
      Offset(size.width, size.height * 0.5),
      horizonPaint..strokeWidth = 4,
    );
  }

  void _drawRoad(Canvas canvas, Size size) {
    final playerZ = state.playerVehicle?.position.z ?? 0;

    // Draw road segments from far to near
    for (int i = drawDistance; i > 0; i--) {
      final z = playerZ + i * 10;
      final screenY = _projectY(i.toDouble(), size);

      if (screenY < 0 || screenY > size.height) continue;

      final scale = _getScale(i.toDouble());
      final roadHalfWidth = (roadWidth * scale) / 2;

      final centerX = size.width / 2;

      // Alternate grass colors for depth perception
      final grassColor = (z ~/ 100) % 2 == 0
          ? const Color(0xFF1a5f1a)
          : const Color(0xFF156315);

      // Draw grass
      final grassPaint = Paint()..color = grassColor;
      canvas.drawRect(
        Rect.fromLTRB(0, screenY, size.width, screenY + scale * 10 + 2),
        grassPaint,
      );

      // Road color (alternate for speed lines effect)
      final roadColor = (z ~/ 50) % 2 == 0
          ? const Color(0xFF333333)
          : const Color(0xFF3a3a3a);

      // Draw road
      final roadPaint = Paint()..color = roadColor;
      canvas.drawRect(
        Rect.fromLTRB(
          centerX - roadHalfWidth,
          screenY,
          centerX + roadHalfWidth,
          screenY + scale * 10 + 2,
        ),
        roadPaint,
      );

      // Draw road markings
      if ((z ~/ 100) % 2 == 0) {
        final linePaint = Paint()
          ..color = Colors.white
          ..strokeWidth = scale * 5;

        // Left edge
        canvas.drawLine(
          Offset(centerX - roadHalfWidth, screenY),
          Offset(centerX - roadHalfWidth, screenY + scale * 10),
          linePaint,
        );

        // Right edge
        canvas.drawLine(
          Offset(centerX + roadHalfWidth, screenY),
          Offset(centerX + roadHalfWidth, screenY + scale * 10),
          linePaint,
        );

        // Center dashed line
        if ((z ~/ 200) % 2 == 0) {
          final centerLinePaint = Paint()
            ..color = Colors.yellow
            ..strokeWidth = scale * 3;
          canvas.drawLine(
            Offset(centerX, screenY),
            Offset(centerX, screenY + scale * 10),
            centerLinePaint,
          );
        }
      }

      // Draw rumble strips
      final rumbleColor = (z ~/ 30) % 2 == 0
          ? const Color(0xFFFF0000)
          : Colors.white;

      final rumblePaint = Paint()..color = rumbleColor;
      final rumbleWidth = scale * 30;

      // Left rumble
      canvas.drawRect(
        Rect.fromLTRB(
          centerX - roadHalfWidth - rumbleWidth,
          screenY,
          centerX - roadHalfWidth,
          screenY + scale * 10 + 1,
        ),
        rumblePaint,
      );

      // Right rumble
      canvas.drawRect(
        Rect.fromLTRB(
          centerX + roadHalfWidth,
          screenY,
          centerX + roadHalfWidth + rumbleWidth,
          screenY + scale * 10 + 1,
        ),
        rumblePaint,
      );
    }
  }

  void _drawVehicles(Canvas canvas, Size size) {
    final playerZ = state.playerVehicle?.position.z ?? 0;

    // Collect all vehicles with their screen positions
    final vehiclesToDraw = <_VehicleDrawData>[];

    for (final vehicle in state.allVehicles) {
      final relativeZ = vehicle.position.z - playerZ;

      // Only draw vehicles in front (and slightly behind)
      if (relativeZ > -20 && relativeZ < drawDistance * 10) {
        final screenY = _projectY(relativeZ / 10, size);
        final scale = _getScale(relativeZ / 10);
        final screenX = size.width / 2 + vehicle.position.x * scale * 50;

        vehiclesToDraw.add(_VehicleDrawData(
          vehicle: vehicle,
          screenX: screenX,
          screenY: screenY,
          scale: scale,
          distance: relativeZ,
          isPlayer: vehicle == state.playerVehicle,
        ));
      }
    }

    // Sort by distance (far to near)
    vehiclesToDraw.sort((a, b) => b.distance.compareTo(a.distance));

    // Draw vehicles
    for (final data in vehiclesToDraw) {
      _drawVehicle(canvas, data);
    }
  }

  void _drawVehicle(Canvas canvas, _VehicleDrawData data) {
    final color = _parseColor(data.vehicle.colorPrimary);
    final scale = data.scale.clamp(0.1, 2.0);

    // Vehicle dimensions
    final width = 80 * scale;
    final height = 40 * scale;
    final bodyHeight = 25 * scale;

    // Shadow
    final shadowPaint = Paint()
      ..color = Colors.black.withAlpha(100)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, 5 * scale);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(data.screenX, data.screenY + height * 0.3),
        width: width * 1.2,
        height: height * 0.5,
      ),
      shadowPaint,
    );

    // Body
    final bodyPaint = Paint()..color = color;
    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(data.screenX, data.screenY - bodyHeight / 2),
        width: width,
        height: bodyHeight,
      ),
      Radius.circular(5 * scale),
    );
    canvas.drawRRect(bodyRect, bodyPaint);

    // Cabin (windshield)
    final cabinPaint = Paint()..color = const Color(0xFF1a1a2e);
    final cabinRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(data.screenX, data.screenY - bodyHeight - 5 * scale),
        width: width * 0.6,
        height: 15 * scale,
      ),
      Radius.circular(3 * scale),
    );
    canvas.drawRRect(cabinRect, cabinPaint);

    // Wheels
    final wheelPaint = Paint()..color = Colors.black;
    final wheelRadius = 8 * scale;

    // Front wheels
    canvas.drawCircle(
      Offset(data.screenX - width * 0.35, data.screenY),
      wheelRadius,
      wheelPaint,
    );
    canvas.drawCircle(
      Offset(data.screenX + width * 0.35, data.screenY),
      wheelRadius,
      wheelPaint,
    );

    // Rear wheels
    canvas.drawCircle(
      Offset(data.screenX - width * 0.35, data.screenY - bodyHeight * 0.2),
      wheelRadius,
      wheelPaint,
    );
    canvas.drawCircle(
      Offset(data.screenX + width * 0.35, data.screenY - bodyHeight * 0.2),
      wheelRadius,
      wheelPaint,
    );

    // Nitro effect for player
    if (data.isPlayer && data.vehicle.isNitroActive) {
      final flameGradient = RadialGradient(
        colors: [
          Colors.cyan.withAlpha(200),
          Colors.blue.withAlpha(150),
          Colors.transparent,
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(data.screenX, data.screenY + bodyHeight * 0.5),
          radius: 30 * scale,
        ),
      );

      canvas.drawCircle(
        Offset(data.screenX, data.screenY + bodyHeight * 0.5),
        30 * scale,
        Paint()..shader = flameGradient,
      );
    }

    // Position indicator for other racers
    if (!data.isPlayer && scale > 0.3) {
      final positionText = TextPainter(
        text: TextSpan(
          text: 'P${data.vehicle.position_in_race}',
          style: TextStyle(
            color: Colors.white,
            fontSize: 12 * scale,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      positionText.layout();
      positionText.paint(
        canvas,
        Offset(
          data.screenX - positionText.width / 2,
          data.screenY - bodyHeight - 25 * scale,
        ),
      );
    }
  }

  void _drawSpeedEffects(Canvas canvas, Size size, double speed) {
    if (speed < 100) return;

    final intensity = ((speed - 100) / 200).clamp(0.0, 1.0);

    // Speed lines
    final random = math.Random(42); // Fixed seed for consistent lines
    final linePaint = Paint()
      ..color = Colors.white.withAlpha((intensity * 100).toInt())
      ..strokeWidth = 2;

    for (int i = 0; i < 20; i++) {
      final x = random.nextDouble() * size.width;
      final startY = size.height * 0.3 + random.nextDouble() * size.height * 0.4;
      final length = 50 + speed * 0.5;

      canvas.drawLine(
        Offset(x, startY),
        Offset(x, startY + length * intensity),
        linePaint,
      );
    }

    // Vignette effect at high speed
    if (intensity > 0.3) {
      final vignettePaint = Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.transparent,
            Colors.black.withAlpha((intensity * 100).toInt()),
          ],
          stops: const [0.5, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

      canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, size.height),
        vignettePaint,
      );
    }
  }

  double _projectY(double distance, Size size) {
    if (distance <= 0) return size.height;
    final scale = cameraDepth / distance;
    return size.height * 0.5 + (cameraHeight * scale);
  }

  double _getScale(double distance) {
    if (distance <= 0) return 2.0;
    return cameraDepth / distance;
  }

  Color _parseColor(String hex) {
    hex = hex.replaceFirst('#', '');
    if (hex.length == 6) {
      return Color(int.parse('FF$hex', radix: 16));
    }
    return Colors.red;
  }

  @override
  bool shouldRepaint(covariant GameRenderer oldDelegate) => true;
}

class _VehicleDrawData {
  final Vehicle vehicle;
  final double screenX;
  final double screenY;
  final double scale;
  final double distance;
  final bool isPlayer;

  _VehicleDrawData({
    required this.vehicle,
    required this.screenX,
    required this.screenY,
    required this.scale,
    required this.distance,
    required this.isPlayer,
  });
}
