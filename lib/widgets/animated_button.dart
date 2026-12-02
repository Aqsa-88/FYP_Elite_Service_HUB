import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/app_strings.dart';

class AnimatedButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final String text;
  final Color color;
  final Color textColor;
  final double? width;
  final double? height;
  final double fontSize;
  final FontWeight fontWeight;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;

  const AnimatedButton({
    super.key,
    required this.onPressed,
    required this.text,
    this.color = const Color(0xFF00675B), // Teal Green default
    this.textColor = Colors.white,
    this.width,
    this.height = 44,
    this.fontSize = 13.5,
    this.fontWeight = FontWeight.w600,
    this.borderRadius = 30.0,
    this.padding,
  });

  @override
  State<AnimatedButton> createState() => _AnimatedButtonState();
}

class _AnimatedButtonState extends State<AnimatedButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  bool _hovered = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    _controller.forward();
  }

  void _onTap() {
    _controller.reverse();
    widget.onPressed?.call();
  }

  void _onTapCancel() {
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onPressed != null;
    return Semantics(
      button: true,
      enabled: isEnabled,
      label: widget.text,
      child: FocusableActionDetector(
        enabled: isEnabled,
        mouseCursor: isEnabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        actions: isEnabled
            ? <Type, Action<Intent>>{
                ActivateIntent: CallbackAction<ActivateIntent>(
                  onInvoke: (_) {
                    widget.onPressed?.call();
                    return null;
                  },
                ),
              }
            : const <Type, Action<Intent>>{},
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: isEnabled ? _onTapDown : null,
            onTap: isEnabled ? _onTap : null,
            onTapCancel: isEnabled ? _onTapCancel : null,
            child: ScaleTransition(
              scale: _scaleAnimation,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: widget.width,
                height: widget.height,
                padding: widget.padding ?? const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: !isEnabled ? Colors.grey.shade400 : widget.color,
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  boxShadow: !isEnabled
                      ? []
                      : [
                          BoxShadow(
                            color: widget.color.withValues(alpha: _hovered ? 0.34 : 0.22),
                            blurRadius: _hovered ? 14 : 8,
                            offset: Offset(0, _hovered ? 5 : 3),
                          ),
                        ],
                ),
                alignment: Alignment.center,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    AppStrings.tx(context, widget.text),
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: widget.fontSize,
                      fontWeight: widget.fontWeight,
                      color: widget.textColor,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
