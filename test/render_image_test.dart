import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_paint/go_paint.dart';

void main() {
  test('Render rich brush art to PNG image using go_paint renderers', () async {
    const width = 1000.0;
    const height = 750.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, width, height));

    // Fill background with warm studio textured paper tone
    final bgPaint = Paint()..color = const Color(0xFFFAF7F0);
    canvas.drawRect(const Rect.fromLTWH(0, 0, width, height), bgPaint);

    // Instances of your actual package renderers:
    const basicInk = BasicInkRenderer();
    final pencil = PencilRenderer();
    final crayon = CrayonRenderer();

    // Helper: generate Stroke and StrokePoint objects for go_paint renderers
    Stroke makeStroke({
      required String id,
      required Color color,
      required double baseWidth,
      required List<Offset> pathPoints,
      double Function(double t)? pressureFn,
    }) {
      final points = <StrokePoint>[];
      for (int i = 0; i < pathPoints.length; i++) {
        final t = i / (pathPoints.length - 1);
        final p = pressureFn != null ? pressureFn(t) : (0.4 + 0.6 * sin(t * pi));
        points.add(StrokePoint(
          position: pathPoints[i],
          timestamp: Duration(milliseconds: i * 16),
          pressure: p.clamp(0.1, 1.0),
        ));
      }
      return Stroke(
        id: id,
        points: points,
        color: color,
        baseWidth: baseWidth,
        isComplete: true,
      );
    }

    // Helper: sample quadratic Bézier curve into stroke point coordinates
    List<Offset> sampleBezier(Offset p0, Offset p1, Offset p2, {int steps = 50}) {
      return List.generate(steps + 1, (i) {
        final t = i / steps;
        final x = (1 - t) * (1 - t) * p0.dx + 2 * (1 - t) * t * p1.dx + t * t * p2.dx;
        final y = (1 - t) * (1 - t) * p0.dy + 2 * (1 - t) * t * p1.dy + t * t * p2.dy;
        return Offset(x, y);
      });
    }

    // -------------------------------------------------------------
    // 1. CRAYON RENDERER: Warm Sun & Sky Aura
    // -------------------------------------------------------------
    const sunCenter = Offset(820, 160);
    for (int r = 20; r <= 60; r += 12) {
      final sunArc1 = List.generate(30, (i) {
        final a = -pi * 0.8 + (i / 29) * pi * 0.9;
        return Offset(sunCenter.dx + r * cos(a), sunCenter.dy + r * sin(a));
      });
      final sunArc2 = List.generate(30, (i) {
        final a = 0.1 * pi + (i / 29) * pi * 0.9;
        return Offset(sunCenter.dx + r * cos(a), sunCenter.dy + r * sin(a));
      });
      crayon.render(
        canvas,
        makeStroke(
          id: 'sun_$r',
          color: Color.lerp(const Color(0xFFF59E0B), const Color(0xFFFDE047), r / 60)!,
          baseWidth: 16.0,
          pathPoints: sunArc1,
        ),
      );
      crayon.render(
        canvas,
        makeStroke(
          id: 'sun_b_$r',
          color: const Color(0xFFF59E0B),
          baseWidth: 16.0,
          pathPoints: sunArc2,
        ),
      );
    }

    // Sunburst rays in pencil
    for (int i = 0; i < 12; i++) {
      final a = i * (2 * pi / 12);
      final p1 = Offset(sunCenter.dx + 78 * cos(a), sunCenter.dy + 78 * sin(a));
      final p2 = Offset(sunCenter.dx + 115 * cos(a), sunCenter.dy + 115 * sin(a));
      pencil.render(
        canvas,
        makeStroke(
          id: 'ray_$i',
          color: const Color(0xFFD97706),
          baseWidth: 3.5,
          pathPoints: [p1, Offset.lerp(p1, p2, 0.5)!, p2],
        ),
      );
    }

    // -------------------------------------------------------------
    // 2. CRAYON & PENCIL RENDERERS: Rolling Hills & Landscape
    // -------------------------------------------------------------
    // Distant mountain (purple/slate crayon)
    final mountain = sampleBezier(
      const Offset(280, 520),
      const Offset(520, 260),
      const Offset(780, 520),
      steps: 60,
    );
    crayon.render(
      canvas,
      makeStroke(
        id: 'mountain_1',
        color: const Color(0xFF64748B),
        baseWidth: 26.0,
        pathPoints: mountain,
      ),
    );

    // Mountain ridges in pencil hatching
    for (int i = 0; i < 15; i++) {
      final start = Offset(430.0 + i * 15, 340.0 + i * 10);
      final end = Offset(start.dx - 25, start.dy + 40);
      pencil.render(
        canvas,
        makeStroke(
          id: 'hatch_$i',
          color: const Color(0xFF334155),
          baseWidth: 2.2,
          pathPoints: [start, end],
        ),
      );
    }

    // Front rolling hills (vibrant greens)
    final hill1 = sampleBezier(
      const Offset(220, 560),
      const Offset(520, 420),
      const Offset(980, 540),
      steps: 70,
    );
    crayon.render(
      canvas,
      makeStroke(
        id: 'hill_1',
        color: const Color(0xFF059669),
        baseWidth: 32.0,
        pathPoints: hill1,
      ),
    );

    final hill2 = sampleBezier(
      const Offset(350, 640),
      const Offset(720, 480),
      const Offset(980, 620),
      steps: 70,
    );
    crayon.render(
      canvas,
      makeStroke(
        id: 'hill_2',
        color: const Color(0xFF10B981),
        baseWidth: 28.0,
        pathPoints: hill2,
      ),
    );

    // River curve in vibrant cyan/blue crayon & ink
    final riverPoints = sampleBezier(
      const Offset(540, 530),
      const Offset(590, 610),
      const Offset(520, 720),
      steps: 50,
    );
    crayon.render(
      canvas,
      makeStroke(
        id: 'river_crayon',
        color: const Color(0xFF0284C7),
        baseWidth: 22.0,
        pathPoints: riverPoints,
      ),
    );
    basicInk.render(
      canvas,
      makeStroke(
        id: 'river_ink',
        color: const Color(0xFF38BDF8),
        baseWidth: 6.0,
        pathPoints: riverPoints,
      ),
    );

    // -------------------------------------------------------------
    // 3. PENCIL RENDERER: Majestic Sketch Tree & Foliage
    // -------------------------------------------------------------
    // Trunk
    final trunk = sampleBezier(
      const Offset(410, 610),
      const Offset(420, 500),
      const Offset(400, 410),
      steps: 40,
    );
    pencil.render(
      canvas,
      makeStroke(
        id: 'tree_trunk',
        color: const Color(0xFF3E2723),
        baseWidth: 16.0,
        pathPoints: trunk,
        pressureFn: (t) => 0.8 + 0.2 * (1 - t),
      ),
    );

    // Branches
    final branch1 = sampleBezier(
      const Offset(412, 470),
      const Offset(360, 430),
      const Offset(320, 410),
      steps: 30,
    );
    pencil.render(
      canvas,
      makeStroke(
        id: 'branch_1',
        color: const Color(0xFF4E342E),
        baseWidth: 8.0,
        pathPoints: branch1,
      ),
    );

    final branch2 = sampleBezier(
      const Offset(410, 450),
      const Offset(460, 410),
      const Offset(490, 390),
      steps: 30,
    );
    pencil.render(
      canvas,
      makeStroke(
        id: 'branch_2',
        color: const Color(0xFF4E342E),
        baseWidth: 7.0,
        pathPoints: branch2,
      ),
    );

    // Tree Foliage loops with Crayon and Pencil
    final foliageColors = [
      const Color(0xFF15803D),
      const Color(0xFF16A34A),
      const Color(0xFF22C55E),
    ];
    final foliageCenters = [
      const Offset(320, 390),
      const Offset(400, 360),
      const Offset(470, 370),
      const Offset(370, 330),
      const Offset(430, 320),
    ];
    for (int i = 0; i < foliageCenters.length; i++) {
      final c = foliageCenters[i];
      final loop = List.generate(35, (j) {
        final a = (j / 34) * 2 * pi;
        final r = 32.0 + (j % 5) * 3;
        return Offset(c.dx + r * cos(a), c.dy + r * sin(a));
      });
      crayon.render(
        canvas,
        makeStroke(
          id: 'foliage_$i',
          color: foliageColors[i % foliageColors.length],
          baseWidth: 18.0,
          pathPoints: loop,
        ),
      );
    }

    // -------------------------------------------------------------
    // 4. BASIC INK RENDERER: Flight Birds in Sky
    // -------------------------------------------------------------
    void drawBird(Offset pos, double scale) {
      final wing1 = sampleBezier(
        Offset(pos.dx - 22 * scale, pos.dy + 8 * scale),
        Offset(pos.dx - 10 * scale, pos.dy - 12 * scale),
        pos,
        steps: 20,
      );
      final wing2 = sampleBezier(
        pos,
        Offset(pos.dx + 10 * scale, pos.dy - 12 * scale),
        Offset(pos.dx + 22 * scale, pos.dy + 8 * scale),
        steps: 20,
      );
      basicInk.render(
        canvas,
        makeStroke(
          id: 'bird_w1_${pos.dx}',
          color: const Color(0xFF1E293B),
          baseWidth: 3.2 * scale,
          pathPoints: wing1,
        ),
      );
      basicInk.render(
        canvas,
        makeStroke(
          id: 'bird_w2_${pos.dx}',
          color: const Color(0xFF1E293B),
          baseWidth: 3.2 * scale,
          pathPoints: wing2,
        ),
      );
    }

    drawBird(const Offset(620, 210), 1.0);
    drawBird(const Offset(660, 180), 0.75);
    drawBird(const Offset(700, 225), 0.60);

    // -------------------------------------------------------------
    // 5. LEFT PANEL: BRUSH SHOWCASE & SWATCH COMPARISON
    // -------------------------------------------------------------
    final panelRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(35, 35, 230, 680),
      const Radius.circular(16),
    );
    canvas.drawRRect(
      panelRect,
      Paint()..color = const Color(0xD9FFFFFF),
    );
    canvas.drawRRect(
      panelRect,
      Paint()
        ..color = const Color(0xFFCBD5E1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Swatches: Pencil
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(50, 55, 120, 18), const Radius.circular(4)),
      Paint()..color = const Color(0xFF334155),
    );
    for (int i = 0; i < 4; i++) {
      final s = sampleBezier(
        Offset(55, 95.0 + i * 28),
        Offset(150, 75.0 + i * 28),
        Offset(245, 105.0 + i * 28),
      );
      pencil.render(
        canvas,
        makeStroke(
          id: 'swatch_pencil_$i',
          color: const Color(0xFF1E293B),
          baseWidth: 2.5 + i * 2.0,
          pathPoints: s,
          pressureFn: (t) => 0.3 + 0.7 * t,
        ),
      );
    }

    // Swatches: Crayon
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(50, 220, 120, 18), const Radius.circular(4)),
      Paint()..color = const Color(0xFFDC2626),
    );
    final crayonColors = [
      const Color(0xFFE11D48),
      const Color(0xFFF97316),
      const Color(0xFF10B981),
      const Color(0xFF2563EB),
    ];
    for (int i = 0; i < 4; i++) {
      final s = sampleBezier(
        Offset(55, 260.0 + i * 32),
        Offset(150, 240.0 + i * 32),
        Offset(245, 270.0 + i * 32),
      );
      crayon.render(
        canvas,
        makeStroke(
          id: 'swatch_crayon_$i',
          color: crayonColors[i],
          baseWidth: 14.0,
          pathPoints: s,
        ),
      );
    }

    // Swatches: Basic Ink
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(50, 410, 120, 18), const Radius.circular(4)),
      Paint()..color = const Color(0xFF7C3AED),
    );
    final inkColors = [
      const Color(0xFF7C3AED),
      const Color(0xFF0D9488),
      const Color(0xFFDB2777),
      const Color(0xFF0F172A),
    ];
    for (int i = 0; i < 4; i++) {
      final s = sampleBezier(
        Offset(55, 450.0 + i * 30),
        Offset(150, 430.0 + i * 30),
        Offset(245, 460.0 + i * 30),
      );
      basicInk.render(
        canvas,
        makeStroke(
          id: 'swatch_ink_$i',
          color: inkColors[i],
          baseWidth: 7.0,
          pathPoints: s,
        ),
      );
    }

    // Dynamic S-curve Calligraphy in bottom panel
    final sCurve = List.generate(60, (i) {
      final t = i / 59;
      final y = 585.0 + t * 105;
      final x = 150.0 + 70 * sin(t * 2 * pi);
      return Offset(x, y);
    });
    crayon.render(
      canvas,
      makeStroke(
        id: 'swatch_scurve_crayon',
        color: const Color(0xFFF59E0B),
        baseWidth: 16.0,
        pathPoints: sCurve,
      ),
    );
    pencil.render(
      canvas,
      makeStroke(
        id: 'swatch_scurve_pencil',
        color: const Color(0xFF0F172A),
        baseWidth: 4.0,
        pathPoints: sCurve,
      ),
    );

    // Rasterize the Flutter canvas to PNG via Skia / Impeller backend
    final picture = recorder.endRecording();
    final img = await picture.toImage(width.toInt(), height.toInt());
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    expect(byteData, isNotNull);

    final buffer = byteData!.buffer.asUint8List();
    expect(buffer, isNotEmpty);
    final tempDir = Directory.systemTemp.createTempSync('go_paint_test_');
    final outputFile = File('${tempDir.path}/go_paint_brushes_sample.png');
    await outputFile.writeAsBytes(buffer);
    expect(outputFile.existsSync(), isTrue);
    tempDir.deleteSync(recursive: true);
  });
}
