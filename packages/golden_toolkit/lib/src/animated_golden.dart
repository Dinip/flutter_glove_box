import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'configuration.dart';
import 'testing_tools.dart';

/// Configuration for capturing animation frames from a self-animating widget.
class AnimatedGoldenConfig {
  const AnimatedGoldenConfig({
    this.duration = const Duration(seconds: 1),
    this.interval = const Duration(milliseconds: 200),
    this.frameSize,
    this.frameLabelStyle,
    this.titleStyle,
  });

  /// Total animation duration to capture.
  final Duration duration;

  /// Time between each captured frame.
  final Duration interval;

  /// Optional fixed size for each frame in the output.
  /// If null, uses the actual rendered size.
  final Size? frameSize;

  /// TextStyle for the timestamp labels below each frame.
  final TextStyle? frameLabelStyle;

  /// TextStyle for the scenario title.
  final TextStyle? titleStyle;

  /// Number of frames that will be captured (including frame at t=0).
  int get frameCount => (duration.inMilliseconds / interval.inMilliseconds).floor() + 1;
}

/// Extension on [WidgetTester] that provides utilities for capturing
/// multi-frame golden images from self-animating widgets.
///
/// This is designed for stateful widgets that have their own internal
/// [AnimationController] and start animating automatically (e.g. in initState).
/// Unlike [GoldenBuilder.addAnimatedScenario] which requires external control
/// of the animation value, this utility pumps the widget through real time
/// intervals and captures screenshots at each step.
extension AnimatedGoldenExtensions on WidgetTester {
  /// Pumps the widget through an animation timeline and compares a composite
  /// golden image showing all captured frames side-by-side.
  ///
  /// The widget is pumped at each [AnimatedGoldenConfig.interval] and a
  /// screenshot is captured. All frames are composited horizontally into a
  /// single golden image with timestamp labels.
  ///
  /// [widget] is the self-animating widget to test.
  ///
  /// [goldenName] is the golden file name (without .png extension).
  ///
  /// [config] controls the capture timing and appearance.
  ///
  /// [wrapper] optionally wraps the widget (defaults to [materialAppWrapper]).
  ///
  /// [surfaceSize] sets the render surface for each frame capture.
  ///
  /// [title] optional title rendered above the frames.
  ///
  /// Example:
  /// ```dart
  /// testGoldens('self-animating widget', (tester) async {
  ///   await tester.pumpAnimatedGolden(
  ///     widget: MyAnimatedWidget(),
  ///     goldenName: 'my_animated_widget_frames',
  ///     config: AnimatedGoldenConfig(
  ///       duration: Duration(seconds: 1),
  ///       interval: Duration(milliseconds: 200),
  ///     ),
  ///   );
  /// });
  /// ```
  Future<void> pumpAnimatedGolden({
    required Widget widget,
    required String goldenName,
    AnimatedGoldenConfig config = const AnimatedGoldenConfig(),
    WidgetWrapper? wrapper,
    Size surfaceSize = const Size(400, 300),
    String? title,
  }) async {
    assert(config.interval.inMilliseconds > 0, 'Interval must be greater than zero');
    assert(
      config.duration.inMilliseconds >= config.interval.inMilliseconds,
      'Duration must be greater than or equal to interval',
    );

    final frames = <_CapturedFrame>[];
    final wrap = wrapper ?? materialAppWrapper();

    // Set up the surface for frame capture
    await binding.setSurfaceSize(surfaceSize);
    view.physicalSize = surfaceSize;
    view.devicePixelRatio = 1.0;

    // Pump the widget initially (t=0)
    await pumpWidget(wrap(
      RepaintBoundary(
        key: const ValueKey('animated_golden_boundary'),
        child: widget,
      ),
    ));
    await pump();

    // Capture frame at t=0
    frames.add(_CapturedFrame(
      elapsed: Duration.zero,
      image: await _captureFrame(),
    ));

    // Pump through each interval and capture
    for (int i = 1; i < config.frameCount; i++) {
      await pump(config.interval);
      final elapsed = Duration(milliseconds: i * config.interval.inMilliseconds);
      frames.add(_CapturedFrame(
        elapsed: elapsed,
        image: await _captureFrame(),
      ));
    }

    // Now build and pump the composite image widget
    final compositeWidget = _AnimatedGoldenComposite(
      frames: frames,
      title: title,
      frameSize: config.frameSize ?? surfaceSize,
      frameLabelStyle: config.frameLabelStyle ?? const TextStyle(fontSize: 11, color: Color(0xFF757575)),
      titleStyle:
          config.titleStyle ?? const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF212121)),
    );

    // Calculate composite surface size
    final frameWidth = config.frameSize?.width ?? surfaceSize.width;
    final frameHeight = config.frameSize?.height ?? surfaceSize.height;
    // Each frame has 4px horizontal padding on each side = 8px per frame + frame width
    final compositeWidth = (frameWidth + 8) * config.frameCount + 16; // 16 for container padding
    final compositeHeight = frameHeight + 80 + (title != null ? 30 : 0); // extra space for labels + padding

    final compositeSize = Size(compositeWidth, compositeHeight);
    await binding.setSurfaceSize(compositeSize);
    view.physicalSize = compositeSize;

    await pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: compositeWidget,
      ),
    );
    await pump();

    // Compare with golden
    final shouldSkip = GoldenToolkit.configuration.skipGoldenAssertion();
    final fileName = GoldenToolkit.configuration.fileNameFactory(goldenName);

    await expectLater(
      find.byType(_AnimatedGoldenComposite),
      matchesGoldenFile(fileName),
      skip: shouldSkip,
    );

    // Clean up captured images
    for (final frame in frames) {
      frame.image.dispose();
    }
  }

  Future<ui.Image> _captureFrame() async {
    final boundary = find.byKey(const ValueKey('animated_golden_boundary'));
    final RenderRepaintBoundary ro = renderObject(boundary);
    return ro.toImage(pixelRatio: 1.0);
  }
}

class _CapturedFrame {
  _CapturedFrame({required this.elapsed, required this.image});

  final Duration elapsed;
  final ui.Image image;
}

class _AnimatedGoldenComposite extends StatelessWidget {
  const _AnimatedGoldenComposite({
    required this.frames,
    required this.frameSize,
    required this.frameLabelStyle,
    required this.titleStyle,
    this.title,
  });

  final List<_CapturedFrame> frames;
  final Size frameSize;
  final TextStyle frameLabelStyle;
  final TextStyle titleStyle;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFEEEEEE),
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (title != null) ...[
            Text(title!, style: titleStyle),
            const SizedBox(height: 8),
          ],
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: frames.map((frame) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${frame.elapsed.inMilliseconds}ms', style: frameLabelStyle),
                    const SizedBox(height: 4),
                    SizedBox(
                      width: frameSize.width,
                      height: frameSize.height,
                      child: RawImage(image: frame.image),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
