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

/// Smooth 60fps skeleton shimmer placeholder replacing jarring loading spinners across Mobile & Web.
class AppShimmerBox extends StatefulWidget {
  final double height;
  final double? width;
  final double borderRadius;

  const AppShimmerBox({
    super.key,
    required this.height,
    this.width,
    this.borderRadius = 14,
  });

  @override
  State<AppShimmerBox> createState() => _AppShimmerBoxState();
}

class _AppShimmerBoxState extends State<AppShimmerBox> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppTheme.isDark(context);
    final base = isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
    final highlight = isDark ? const Color(0xFF334155) : const Color(0xFFF1F5F9);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final slide = _controller.value * 2 - 0.5;
        return Container(
          width: widget.width ?? double.infinity,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            gradient: LinearGradient(
              begin: Alignment(-1.0 + slide, 0),
              end: Alignment(0.5 + slide, 0),
              colors: [base, highlight, base],
            ),
          ),
        );
      },
    );
  }
}

/// Standardized skeleton card list matching [AppColors] surfaces for loading states.
class AppSkeletonList extends StatelessWidget {
  final int count;
  final double cardHeight;

  const AppSkeletonList({super.key, this.count = 4, this.cardHeight = 96});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: count,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, index) => AppShimmerBox(height: cardHeight, borderRadius: 16),
    );
  }
}

/// Animated numeric KPI counter (e.g. `PKR 12,500`) mirrored with Web Admin counter transitions.
class AppCountUpText extends StatelessWidget {
  final double target;
  final String prefix;
  final String suffix;
  final TextStyle? style;

  const AppCountUpText({
    super.key,
    required this.target,
    this.prefix = '',
    this.suffix = '',
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: target),
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return Text(
          '$prefix${value.toStringAsFixed(0)}$suffix',
          style: style,
        );
      },
    );
  }
}

/// Tactile press-down spring scale micro-interaction (`0.97x`) for cards and primary CTAs.
class AppScaleTap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;

  const AppScaleTap({super.key, required this.child, this.onTap});

  @override
  State<AppScaleTap> createState() => _AppScaleTapState();
}

class _AppScaleTapState extends State<AppScaleTap> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Pulsing live activity dot (`Online`, `Active`, `On The Way`) mirrored with Web Admin `.pulse-dot`.
class AppPulseDot extends StatefulWidget {
  final Color color;
  final double size;

  const AppPulseDot({super.key, this.color = AppColors.success, this.size = 9});

  @override
  State<AppPulseDot> createState() => _AppPulseDotState();
}

class _AppPulseDotState extends State<AppPulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1.0).animate(_ctrl),
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.85, end: 1.18).animate(_ctrl),
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}
