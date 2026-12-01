import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Subtle 60fps staggered fade + upward entrance animation for cards and sections.
class AppFadeSlideIn extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration duration;

  const AppFadeSlideIn({
    super.key,
    required this.child,
    this.index = 0,
    this.duration = const Duration(milliseconds: 320),
  });

  @override
  State<AppFadeSlideIn> createState() => _AppFadeSlideInState();
}

class _AppFadeSlideInState extends State<AppFadeSlideIn> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    final delayMs = (widget.index.clamp(0, 8) * 35);
    if (delayMs == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _visible = true);
      });
    } else {
      Future<void>.delayed(Duration(milliseconds: delayMs), () {
        if (mounted) setState(() => _visible = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: widget.duration,
      curve: Curves.easeOutCubic,
      child: AnimatedSlide(
        offset: _visible ? Offset.zero : const Offset(0, 0.04),
        duration: widget.duration,
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Interactive rounded card with subtle desktop/touch elevation and brand border focus.
class AppHoverCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderRadius;

  const AppHoverCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
    this.margin = const EdgeInsets.only(bottom: 14),
    this.backgroundColor,
    this.borderColor,
    this.borderRadius = 18,
  });

  @override
  State<AppHoverCard> createState() => _AppHoverCardState();
}

class _AppHoverCardState extends State<AppHoverCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDesktop = kIsWeb ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux;
    final elevated = isDesktop && _hovered;

    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      margin: widget.margin,
      padding: widget.padding,
      transform: elevated ? Matrix4.translationValues(0, -2, 0) : Matrix4.identity(),
      decoration: BoxDecoration(
        color: widget.backgroundColor ?? AppTheme.surfaceColor(context),
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(
          color: elevated
              ? AppTheme.accentColor(context).withValues(alpha: 0.45)
              : (widget.borderColor ?? AppTheme.borderColor(context)),
          width: elevated ? 1.4 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: elevated ? 0.08 : 0.03),
            blurRadius: elevated ? 16 : 8,
            offset: Offset(0, elevated ? 6 : 3),
          ),
        ],
      ),
      child: widget.child,
    );

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: widget.onTap != null
          ? InkWell(
              onTap: widget.onTap,
              borderRadius: BorderRadius.circular(widget.borderRadius),
              child: card,
            )
          : card,
    );
  }
}
