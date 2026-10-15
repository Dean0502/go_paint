import 'package:flutter_test/flutter_test.dart';
import 'package:go_paint/go_paint.dart';

void main() {
  group('KidzCanvasController Tests', () {
    test('Records pointer lifecycle and accumulates completed stroke', () {
      final controller = KidzCanvasController();
      int notifyCount = 0;
      controller.addListener(() => notifyCount++);

      expect(controller.strokes, isEmpty);
      expect(controller.activeStroke, isNull);
      expect(controller.isDrawing, isFalse);

      // 1. Pointer Down
      controller.handlePointerDown(const PointerSample(
        position: Offset(10, 10),
        timestamp: Duration.zero,
        pointerId: 1,
      ));

      expect(controller.isDrawing, isTrue);
      expect(controller.activeStroke, isNotNull);
      expect(notifyCount, greaterThan(0));

      // 2. Pointer Move
      controller.handlePointerMove(const PointerSample(
        position: Offset(30, 30),
        timestamp: Duration(milliseconds: 16),
        pointerId: 1,
      ));

      expect(controller.activeStroke!.points.length, greaterThanOrEqualTo(1));

      // 3. Pointer Up
      controller.handlePointerUp(const PointerSample(
        position: Offset(50, 50),
        timestamp: Duration(milliseconds: 32),
        pointerId: 1,
      ));

      expect(controller.isDrawing, isFalse);
      expect(controller.activeStroke, isNull);
      expect(controller.strokes.length, equals(1));
      expect(controller.strokes.first.isComplete, isTrue);
    });

    test('Undo and redo accurately manage history stack', () {
      final controller = KidzCanvasController();

      // Add two strokes
      for (int i = 0; i < 2; i++) {
        controller.handlePointerDown(PointerSample(
          position: Offset(i * 20.0, 0),
          timestamp: Duration.zero,
          pointerId: 1,
        ));
        controller.handlePointerMove(PointerSample(
          position: Offset(i * 20.0 + 10.0, 10),
          timestamp: const Duration(milliseconds: 10),
          pointerId: 1,
        ));
        controller.handlePointerUp(PointerSample(
          position: Offset(i * 20.0 + 20.0, 20),
          timestamp: const Duration(milliseconds: 20),
          pointerId: 1,
        ));
      }

      expect(controller.strokes.length, equals(2));
      expect(controller.canUndo, isTrue);
      expect(controller.canRedo, isFalse);

      // Undo one stroke
      controller.undo();
      expect(controller.strokes.length, equals(1));
      expect(controller.canRedo, isTrue);

      // Redo
      controller.redo();
      expect(controller.strokes.length, equals(2));
      expect(controller.canRedo, isFalse);
    });

    test('Clear resets all strokes and history', () {
      final controller = KidzCanvasController();
      controller.handlePointerDown(const PointerSample(
          position: Offset(10, 10), timestamp: Duration.zero, pointerId: 1));
      controller.handlePointerUp(const PointerSample(
          position: Offset(20, 20),
          timestamp: Duration(milliseconds: 10),
          pointerId: 1));

      expect(controller.strokes.length, equals(1));
      controller.clear();
      expect(controller.strokes, isEmpty);
      expect(controller.canUndo, isFalse);
      expect(controller.canRedo, isFalse);
    });

    test('Swept eraser detects fast swipe crossing a stroke segment', () {
      final controller = KidzCanvasController(eraserRadius: 10.0);

      // Create a vertical stroke from (100, 20) to (100, 180)
      controller.handlePointerDown(const PointerSample(
        position: Offset(100, 20),
        timestamp: Duration.zero,
        pointerId: 1,
      ));
      controller.handlePointerMove(const PointerSample(
        position: Offset(100, 180),
        timestamp: Duration(milliseconds: 20),
        pointerId: 1,
      ));
      controller.handlePointerUp(const PointerSample(
        position: Offset(100, 180),
        timestamp: Duration(milliseconds: 40),
        pointerId: 1,
      ));

      expect(controller.strokes.length, equals(1));

      // Activate eraser
      controller.activeTool = CanvasTool.eraser;

      // Fast swipe jumping completely across x=100 from (40, 100) to (160, 100)
      controller.handlePointerDown(const PointerSample(
        position: Offset(40, 100),
        timestamp: Duration(milliseconds: 60),
        pointerId: 2,
      ));
      controller.handlePointerMove(const PointerSample(
        position: Offset(160, 100),
        timestamp: Duration(milliseconds: 80),
        pointerId: 2,
      ));
      controller.handlePointerUp(const PointerSample(
        position: Offset(160, 100),
        timestamp: Duration(milliseconds: 100),
        pointerId: 2,
      ));

      // Swept segment math should have detected intersection and erased the stroke
      expect(controller.strokes, isEmpty);
      expect(controller.canUndo, isTrue);

      // Single undo restores the erased stroke
      controller.undo();
      expect(controller.strokes.length, equals(1));
    });

    test('Batch eraser gesture undo restores multiple erased strokes in one step', () {
      final controller = KidzCanvasController(eraserRadius: 12.0);

      // Draw 3 horizontal parallel strokes
      for (int i = 0; i < 3; i++) {
        final y = 50.0 + i * 40.0;
        controller.handlePointerDown(PointerSample(
          position: Offset(50, y),
          timestamp: Duration.zero,
          pointerId: 1,
        ));
        controller.handlePointerMove(PointerSample(
          position: Offset(150, y),
          timestamp: const Duration(milliseconds: 5),
          pointerId: 1,
        ));
        controller.handlePointerUp(PointerSample(
          position: Offset(150, y),
          timestamp: const Duration(milliseconds: 10),
          pointerId: 1,
        ));
      }

      expect(controller.strokes.length, equals(3));

      // Erase all 3 in a single downward swipe
      controller.activeTool = CanvasTool.eraser;
      controller.handlePointerDown(const PointerSample(
        position: Offset(100, 30),
        timestamp: Duration(milliseconds: 50),
        pointerId: 2,
      ));
      controller.handlePointerMove(const PointerSample(
        position: Offset(100, 160),
        timestamp: Duration(milliseconds: 80),
        pointerId: 2,
      ));
      controller.handlePointerUp(const PointerSample(
        position: Offset(100, 160),
        timestamp: Duration(milliseconds: 100),
        pointerId: 2,
      ));

      expect(controller.strokes, isEmpty);

      // Single undo restores ALL 3 strokes in their original layer order
      controller.undo();
      expect(controller.strokes.length, equals(3));

      // Redo removes all 3 strokes atomically
      controller.redo();
      expect(controller.strokes, isEmpty);
    });
  });
}
