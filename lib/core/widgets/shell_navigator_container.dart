import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:anilord/core/theme/app_tokens.dart';

/// Keeps all four tab branches mounted, so each keeps its state and scroll
/// position, and switches between them with Material's fade-through motion:
/// the outgoing branch fades out quickly while the incoming one fades in,
/// settling from 92% scale.
class ShellNavigatorContainer extends StatefulWidget {
  const ShellNavigatorContainer({
    required this.navigationShell,
    required this.children,
    super.key,
  });

  final StatefulNavigationShell navigationShell;
  final List<Widget> children;

  @override
  State<ShellNavigatorContainer> createState() =>
      _ShellNavigatorContainerState();
}

class _ShellNavigatorContainerState extends State<ShellNavigatorContainer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _outgoingOpacity;
  late final Animation<double> _incomingOpacity;
  late final Animation<double> _incomingScale;

  late int _currentIndex;
  late int _outgoingIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.navigationShell.currentIndex;
    _outgoingIndex = _currentIndex;

    _controller =
        AnimationController(
          vsync: this,
          duration: AppDurations.normal,
          value: 1,
        )..addStatusListener(_handleStatus);

    _outgoingOpacity = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(
          0,
          AppMotion.outgoingEnd,
          curve: Curves.easeOut,
        ),
      ),
    );
    _incomingOpacity = CurveTween(
      curve: const Interval(
        AppMotion.incomingStart,
        1,
        curve: AppCurves.standard,
      ),
    ).animate(_controller);
    _incomingScale = Tween<double>(
      begin: AppMotion.incomingScaleFrom,
      end: 1,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(
          AppMotion.incomingStart,
          1,
          curve: AppCurves.standard,
        ),
      ),
    );
  }

  @override
  void didUpdateWidget(covariant ShellNavigatorContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    final int nextIndex = widget.navigationShell.currentIndex;
    if (nextIndex == _currentIndex) return;
    _outgoingIndex = _currentIndex;
    _currentIndex = nextIndex;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    if (_outgoingIndex == _currentIndex) return;
    setState(() => _outgoingIndex = _currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (int index = 0; index < widget.children.length; index++)
          _branch(index),
      ],
    );
  }

  Widget _branch(int index) {
    final bool isCurrent = index == _currentIndex;
    final bool isOutgoing = index == _outgoingIndex && !isCurrent;

    Widget content = widget.children[index];
    if (isCurrent) {
      content = FadeTransition(
        opacity: _incomingOpacity,
        child: ScaleTransition(scale: _incomingScale, child: content),
      );
    } else if (isOutgoing) {
      content = FadeTransition(opacity: _outgoingOpacity, child: content);
    }

    return Offstage(
      offstage: !isCurrent && !isOutgoing,
      child: TickerMode(
        enabled: isCurrent,
        child: IgnorePointer(ignoring: !isCurrent, child: content),
      ),
    );
  }
}
