import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_toolkit/golden_toolkit.dart';

void main() {
  group('pumpAnimatedGolden - self-animating widgets', () {
    group('basic functionality', () {
      testGoldens('captures fade animation frames from self-animating widget', (tester) async {
        await tester.pumpAnimatedGolden(
          widget: const SelfAnimatingFadeWidget(
            duration: Duration(seconds: 1),
          ),
          goldenName: 'animated/fade',
          config: const AnimatedGoldenConfig(
            duration: Duration(seconds: 1),
            interval: Duration(milliseconds: 200),
          ),
          surfaceSize: const Size(120, 120),
          title: 'Fade Animation',
        );
      });

      testGoldens('captures slide animation frames from self-animating widget', (tester) async {
        await tester.pumpAnimatedGolden(
          widget: const SelfAnimatingSlideWidget(
            duration: Duration(seconds: 1),
          ),
          goldenName: 'animated/slide',
          config: const AnimatedGoldenConfig(
            duration: Duration(seconds: 1),
            interval: Duration(milliseconds: 250),
          ),
          surfaceSize: const Size(120, 120),
          title: 'Slide Animation',
        );
      });

      testGoldens('captures color animation frames from self-animating widget', (tester) async {
        await tester.pumpAnimatedGolden(
          widget: const SelfAnimatingColorWidget(
            duration: Duration(milliseconds: 600),
          ),
          goldenName: 'animated/color',
          config: const AnimatedGoldenConfig(
            duration: Duration(milliseconds: 600),
            interval: Duration(milliseconds: 150),
          ),
          surfaceSize: const Size(80, 80),
          title: 'Color Transition',
        );
      });
    });

    group('config validation', () {
      testGoldens('works with custom frame size', (tester) async {
        await tester.pumpAnimatedGolden(
          widget: const SelfAnimatingFadeWidget(
            duration: Duration(milliseconds: 500),
          ),
          goldenName: 'animated/custom_frame_size',
          config: const AnimatedGoldenConfig(
            duration: Duration(milliseconds: 500),
            interval: Duration(milliseconds: 250),
            frameSize: Size(80, 80),
          ),
          surfaceSize: const Size(120, 120),
          title: 'Custom Frame Size',
        );
      });

      testGoldens('works without title', (tester) async {
        await tester.pumpAnimatedGolden(
          widget: const SelfAnimatingFadeWidget(
            duration: Duration(milliseconds: 400),
          ),
          goldenName: 'animated/no_title',
          config: const AnimatedGoldenConfig(
            duration: Duration(milliseconds: 400),
            interval: Duration(milliseconds: 200),
          ),
          surfaceSize: const Size(100, 100),
        );
      });

      testGoldens('works when duration equals interval (single frame beyond t=0)', (tester) async {
        await tester.pumpAnimatedGolden(
          widget: const SelfAnimatingFadeWidget(
            duration: Duration(milliseconds: 500),
          ),
          goldenName: 'animated/single_interval',
          config: const AnimatedGoldenConfig(
            duration: Duration(milliseconds: 500),
            interval: Duration(milliseconds: 500),
          ),
          surfaceSize: const Size(100, 100),
          title: 'Single Interval',
        );
      });
    });

    group('AnimatedGoldenConfig', () {
      test('calculates correct frameCount', () {
        const config = AnimatedGoldenConfig(
          duration: Duration(seconds: 1),
          interval: Duration(milliseconds: 200),
        );
        // 0ms, 200ms, 400ms, 600ms, 800ms, 1000ms = 6 frames
        expect(config.frameCount, 6);
      });

      test('frameCount for duration equal to interval', () {
        const config = AnimatedGoldenConfig(
          duration: Duration(milliseconds: 200),
          interval: Duration(milliseconds: 200),
        );
        // 0ms, 200ms = 2 frames
        expect(config.frameCount, 2);
      });

      test('frameCount for non-evenly-divisible duration', () {
        const config = AnimatedGoldenConfig(
          duration: Duration(milliseconds: 500),
          interval: Duration(milliseconds: 200),
        );
        // floor(500/200) + 1 = 2 + 1 = 3 frames: 0ms, 200ms, 400ms
        expect(config.frameCount, 3);
      });
    });

    group('assertions', () {
      testGoldens('asserts interval is greater than zero', (tester) async {
        expect(
          () => tester.pumpAnimatedGolden(
            widget: const SelfAnimatingFadeWidget(),
            goldenName: 'should_fail',
            config: const AnimatedGoldenConfig(
              duration: Duration(seconds: 1),
              interval: Duration.zero,
            ),
          ),
          throwsAssertionError,
        );
      });

      testGoldens('asserts duration >= interval', (tester) async {
        expect(
          () => tester.pumpAnimatedGolden(
            widget: const SelfAnimatingFadeWidget(),
            goldenName: 'should_fail',
            config: const AnimatedGoldenConfig(
              duration: Duration(milliseconds: 100),
              interval: Duration(milliseconds: 200),
            ),
          ),
          throwsAssertionError,
        );
      });
    });

    group('integration with wrapper', () {
      testGoldens('works with custom wrapper providing theme', (tester) async {
        await tester.pumpAnimatedGolden(
          widget: const SelfAnimatingFadeWidget(
            duration: Duration(milliseconds: 600),
          ),
          goldenName: 'animated/with_theme',
          config: const AnimatedGoldenConfig(
            duration: Duration(milliseconds: 600),
            interval: Duration(milliseconds: 200),
          ),
          wrapper: materialAppWrapper(
            theme: ThemeData.dark(),
          ),
          surfaceSize: const Size(120, 120),
          title: 'With Dark Theme',
        );
      });
    });
  });
}

/// A self-animating widget that fades in over [duration].
/// The AnimationController is entirely internal and starts automatically.
class SelfAnimatingFadeWidget extends StatefulWidget {
  const SelfAnimatingFadeWidget({
    this.duration = const Duration(seconds: 1),
    this.child,
    super.key,
  });

  final Duration duration;
  final Widget? child;

  @override
  State<SelfAnimatingFadeWidget> createState() => _SelfAnimatingFadeWidgetState();
}

class _SelfAnimatingFadeWidgetState extends State<SelfAnimatingFadeWidget> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Opacity(
        opacity: _controller.value,
        child: child,
      ),
      child: widget.child ??
          Container(
            width: 100,
            height: 100,
            color: Colors.blue,
            child: const Center(
              child: Text('Hello', style: TextStyle(color: Colors.white)),
            ),
          ),
    );
  }
}

/// A self-animating widget that slides in from the left.
class SelfAnimatingSlideWidget extends StatefulWidget {
  const SelfAnimatingSlideWidget({
    this.duration = const Duration(seconds: 1),
    super.key,
  });

  final Duration duration;

  @override
  State<SelfAnimatingSlideWidget> createState() => _SelfAnimatingSlideWidgetState();
}

class _SelfAnimatingSlideWidgetState extends State<SelfAnimatingSlideWidget> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(-1.0, 0.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: _slideAnimation,
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          color: Colors.green,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Center(
          child: Icon(Icons.check, color: Colors.white),
        ),
      ),
    );
  }
}

/// A self-animating widget with a color tween.
class SelfAnimatingColorWidget extends StatefulWidget {
  const SelfAnimatingColorWidget({
    this.duration = const Duration(milliseconds: 600),
    super.key,
  });

  final Duration duration;

  @override
  State<SelfAnimatingColorWidget> createState() => _SelfAnimatingColorWidgetState();
}

class _SelfAnimatingColorWidgetState extends State<SelfAnimatingColorWidget> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Color?> _colorAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _colorAnimation = ColorTween(
      begin: Colors.red,
      end: Colors.blue,
    ).animate(_controller);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _colorAnimation,
      builder: (context, child) => Container(
        width: 60,
        height: 60,
        color: _colorAnimation.value,
      ),
    );
  }
}
