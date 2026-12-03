import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:w51/app/theme/app_typography.dart';

enum IntroCurtainPhase {
  hidden,
  launchIntro,
  loading,
  revealing,
  cancelling,
}

class IntroCurtainState {
  const IntroCurtainState({
    required this.phase,
    required this.subtitle,
    required this.runId,
  });

  final IntroCurtainPhase phase;
  final String subtitle;
  final int runId;

  bool get isVisible => phase != IntroCurtainPhase.hidden;
}

final introCurtainProvider =
    NotifierProvider<IntroCurtainController, IntroCurtainState>(
  IntroCurtainController.new,
);

class IntroCurtainController extends Notifier<IntroCurtainState> {
  @override
  IntroCurtainState build() => const IntroCurtainState(
        phase: IntroCurtainPhase.launchIntro,
        subtitle: 'WEDDING ORGANIZER',
        runId: 1,
      );

  void beginLoading({String subtitle = 'MEMVERIFIKASI AKUN'}) {
    state = IntroCurtainState(
      phase: IntroCurtainPhase.loading,
      subtitle: subtitle,
      runId: state.runId + 1,
    );
  }

  void reveal({String subtitle = 'CLIENT PORTAL'}) {
    if (state.phase == IntroCurtainPhase.loading) {
      state = IntroCurtainState(
        phase: IntroCurtainPhase.revealing,
        subtitle: subtitle,
        runId: state.runId,
      );
      return;
    }

    state = IntroCurtainState(
      phase: IntroCurtainPhase.launchIntro,
      subtitle: subtitle,
      runId: state.runId + 1,
    );
  }

  void cancel() {
    if (!state.isVisible) return;
    state = IntroCurtainState(
      phase: IntroCurtainPhase.cancelling,
      subtitle: state.subtitle,
      runId: state.runId,
    );
  }

  void dismiss() {
    if (!state.isVisible) return;
    state = IntroCurtainState(
      phase: IntroCurtainPhase.hidden,
      subtitle: state.subtitle,
      runId: state.runId,
    );
  }
}

/// Menandai apakah tirai masih menutupi layar agar [AppImage] menunda decode
/// gambar & query SQLite cache sampai tirai selesai terangkat.
class IntroCurtainScope extends InheritedWidget {
  const IntroCurtainScope({
    super.key,
    required this.isCovering,
    required super.child,
  });

  final bool isCovering;

  static bool isCoveringOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<IntroCurtainScope>()
          ?.isCovering ??
      false;

  @override
  bool updateShouldNotify(IntroCurtainScope oldWidget) =>
      isCovering != oldWidget.isCovering;
}

/// Wrapper root aplikasi yang menampilkan tirai intro Maroon-Gold.
class IntroCurtainHost extends ConsumerWidget {
  const IntroCurtainHost({
    super.key,
    required this.child,
    this.onWaitStartup,
  });

  final Widget child;
  final Future<void> Function()? onWaitStartup;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final curtain = ref.watch(introCurtainProvider);

    return Stack(
      children: [
        IntroCurtainScope(
          isCovering: curtain.isVisible,
          child: TickerMode(
            enabled: !curtain.isVisible,
            child: RepaintBoundary(child: child),
          ),
        ),
        if (curtain.isVisible)
          Positioned.fill(
            child: _IntroCurtainLayer(
              key: ValueKey(curtain.runId),
              phase: curtain.phase,
              subtitle: curtain.subtitle,
              onWaitStartup: curtain.phase == IntroCurtainPhase.launchIntro
                  ? onWaitStartup
                  : null,
              onFinished: () =>
                  ref.read(introCurtainProvider.notifier).dismiss(),
            ),
          ),
      ],
    );
  }
}

class _IntroCurtainLayer extends StatefulWidget {
  const _IntroCurtainLayer({
    super.key,
    required this.phase,
    required this.subtitle,
    required this.onFinished,
    this.onWaitStartup,
  });

  final IntroCurtainPhase phase;
  final String subtitle;
  final Future<void> Function()? onWaitStartup;
  final VoidCallback onFinished;

  @override
  State<_IntroCurtainLayer> createState() => _IntroCurtainLayerState();
}

class _IntroCurtainLayerState extends State<_IntroCurtainLayer>
    with TickerProviderStateMixin {
  static const _maroonDark = Color(0xFF5C1620);
  static const _gold = Color(0xFFB08D57);

  static const _logoStyle = TextStyle(
    fontFamily: 'serif',
    fontSize: 42,
    fontWeight: FontWeight.w500,
    letterSpacing: 1.0,
    height: 1.1,
    color: Colors.white,
    decoration: TextDecoration.none,
  );

  static const _subStyle = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w500,
    letterSpacing: 3.6,
    height: 1.4,
    color: Color(0xC7FFFFFF),
    decoration: TextDecoration.none,
  );

  static final bool _isFlutterTest =
      !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  late final AnimationController _enterController;
  late final AnimationController _exitController;
  AnimationController? _pulseController;
  Animation<double>? _pulseOpacity;
  Ticker? _activeTicker;

  late final Animation<double> _enterOpacity;
  late final Animation<Offset> _enterOffset;
  late final Animation<double> _exitCurve;

  bool _initialized = false;
  bool _exitScheduled = false;

  @override
  void initState() {
    super.initState();
    _enterController = AnimationController(vsync: this);
    _exitController = AnimationController(vsync: this);

    final enterCurved = CurvedAnimation(
      parent: _enterController,
      curve: Curves.easeOutCubic,
    );
    _enterOpacity = enterCurved;
    _enterOffset = Tween<Offset>(
      begin: const Offset(0, 0.14),
      end: Offset.zero,
    ).animate(enterCurved);

    _exitCurve = CurvedAnimation(
      parent: _exitController,
      curve: Curves.fastOutSlowIn,
    );
  }

  static Future<void> _safeWait(Future<Object?> future, Duration maxWait) async {
    try {
      await Future.any<Object?>([future, Future<void>.delayed(maxWait)]);
    } catch (_) {}
  }

  Future<void> _pumpFrame() {
    final completer = Completer<void>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!completer.isCompleted) completer.complete();
    });
    WidgetsBinding.instance.scheduleFrame();
    return Future.any([
      completer.future,
      Future<void>.delayed(const Duration(milliseconds: 500)),
    ]);
  }

  /// Menjalankan [controller] dari 0.0 -> 1.0 dengan batas langkah waktu maks.
  /// 20ms per frame agar baik animasi masuk logo maupun animasi naiknya tirai
  /// tidak pernah ter-skip meskipun ada frame cold-start yang berat.
  Future<void> _animateClamped(
    AnimationController controller, {
    required double durationMs,
  }) {
    if (!mounted) return Future<void>.value();
    final completer = Completer<void>();
    controller.value = 0.0;
    Duration? lastTick;
    _activeTicker?.dispose();

    _activeTicker = createTicker((elapsed) {
      if (!mounted) {
        _activeTicker?.stop();
        if (!completer.isCompleted) completer.complete();
        return;
      }
      final dtMs = lastTick == null
          ? 16.0
          : (elapsed - lastTick!).inMicroseconds / 1000.0;
      lastTick = elapsed;
      final stepMs = _isFlutterTest ? dtMs : dtMs.clamp(4.0, 20.0);
      final next = (controller.value + stepMs / durationMs).clamp(0.0, 1.0);
      controller.value = next;
      if (next >= 1.0) {
        _activeTicker?.stop();
        if (!completer.isCompleted) completer.complete();
      }
    })
      ..start();

    return completer.future;
  }

  void _startExit({required double durationMs}) {
    if (!mounted || _exitScheduled) return;
    _exitScheduled = true;
    _pulseController?.stop();
    _animateClamped(_exitController, durationMs: durationMs).then((_) {
      if (mounted) widget.onFinished();
    });
  }

  Future<void> _runLaunchSequence() async {
    // 1. Mulai request data awal di latar belakang sambil memberi jeda 260ms
    //    agar transisi native splash Android pada `flutter run` selesai dulu
    //    sebelum animasi teks MyDream muncul (tidak terlewat di balik splash).
    final dataFuture = widget.onWaitStartup != null
        ? _safeWait(widget.onWaitStartup!(), const Duration(milliseconds: 1300))
        : Future<void>.value();

    await Future<void>.delayed(const Duration(milliseconds: 260));
    if (!mounted) return;
    await _pumpFrame();
    if (!mounted) return;

    // 2. Jalankan animasi masuk logo MyDream + garis emas + subtitle (440ms)
    //    dengan frame-clamping agar tidak pernah ter-skip saat cold-start.
    await _animateClamped(_enterController, durationMs: 440);
    if (!mounted) return;

    // 3. Tunggu data HomePage & GoogleFonts selesai di balik tirai yang diam
    //    (ditambah tahan minimal 260ms agar logo terbaca jelas).
    await Future.wait([
      Future<void>.delayed(const Duration(milliseconds: 260)),
      dataFuture,
      if (AppTypography.useGoogleFonts)
        _safeWait(
          GoogleFonts.pendingFonts(),
          const Duration(milliseconds: 700),
        ),
    ]);
    if (!mounted) return;

    // 4. Biarkan HomePage merender layout-nya di balik tirai selama 2 frame,
    //    lalu angkat tirai ke atas dengan mulus.
    await _pumpFrame();
    if (!mounted) return;
    await _pumpFrame();
    if (!mounted) return;

    _startExit(durationMs: 480);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (disableAnimations) {
      if (widget.phase != IntroCurtainPhase.loading) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onFinished();
        });
      }
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      switch (widget.phase) {
        case IntroCurtainPhase.launchIntro:
          _runLaunchSequence();
        case IntroCurtainPhase.loading:
          _animateClamped(_enterController, durationMs: 360);
          _pulseController = AnimationController(
            vsync: this,
            duration: const Duration(milliseconds: 900),
          )..repeat(reverse: true);
          _pulseOpacity = Tween<double>(begin: 0.45, end: 1.0).animate(
            CurvedAnimation(parent: _pulseController!, curve: Curves.easeInOut),
          );
          setState(() {});
        case IntroCurtainPhase.revealing:
          _enterController.value = 1.0;
          Future<void>.delayed(const Duration(milliseconds: 220), () {
            _startExit(durationMs: 480);
          });
        case IntroCurtainPhase.cancelling:
          _startExit(durationMs: 200);
        case IntroCurtainPhase.hidden:
          break;
      }
    });
  }

  @override
  void didUpdateWidget(covariant _IntroCurtainLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.phase == widget.phase) return;
    if (widget.phase == IntroCurtainPhase.revealing) {
      Future<void>.delayed(const Duration(milliseconds: 220), () {
        _startExit(durationMs: 480);
      });
    } else if (widget.phase == IntroCurtainPhase.cancelling) {
      _startExit(durationMs: 200);
    }
  }

  @override
  void dispose() {
    _activeTicker?.dispose();
    _enterController.dispose();
    _exitController.dispose();
    _pulseController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCancelling = widget.phase == IntroCurtainPhase.cancelling;

    Widget goldLine = const SizedBox(
      height: 1.5,
      width: 144,
      child: ColoredBox(color: _gold),
    );
    if (widget.phase == IntroCurtainPhase.loading && _pulseOpacity != null) {
      goldLine = FadeTransition(opacity: _pulseOpacity!, child: goldLine);
    }

    final Widget surface = RepaintBoundary(
      child: ColoredBox(
        color: _maroonDark,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: FadeTransition(
              opacity: _enterOpacity,
              child: SlideTransition(
                position: _enterOffset,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('MyDream', style: _logoStyle),
                    const SizedBox(height: 14),
                    goldLine,
                    const SizedBox(height: 14),
                    Text(
                      widget.subtitle.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: _subStyle,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (isCancelling) {
      return FadeTransition(
        opacity: ReverseAnimation(_exitCurve),
        child: surface,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        return AnimatedBuilder(
          animation: _exitCurve,
          child: surface,
          builder: (context, child) => Transform.translate(
            offset: Offset(0, -height * _exitCurve.value),
            child: child,
          ),
        );
      },
    );
  }
}
