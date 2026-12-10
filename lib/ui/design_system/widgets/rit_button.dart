import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../colors.dart';
import '../icons.dart';
import '../typography.dart';

enum RitButtonKind { primary, secondary, ghost, danger }

/// زر كبير (٥٦ بكسل كحد أدنى) لإيد مدهنة: بيغطس لتحت لما يتضغط
/// (ظل صلب بدل ظل ناعم) وبيهتز اهتزاز خفيف.
class RitButton extends StatefulWidget {
  final String label;
  final String? icon;
  final VoidCallback? onPressed;
  final RitButtonKind kind;
  final double height;
  final bool expand;
  final double fontSize;

  /// زر أيقونة فقط (الاسم بيتقري لقارئات الشاشة).
  final bool iconOnly;

  const RitButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.kind = RitButtonKind.primary,
    this.height = 60,
    this.expand = true,
    this.fontSize = 20,
    this.iconOnly = false,
  });

  @override
  State<RitButton> createState() => _RitButtonState();
}

class _RitButtonState extends State<RitButton> {
  bool _down = false;

  Color _bg(RitPalette p) {
    switch (widget.kind) {
      case RitButtonKind.primary:
        return p.accent;
      case RitButtonKind.secondary:
        return p.surfaceHi;
      case RitButtonKind.ghost:
        return Colors.transparent;
      case RitButtonKind.danger:
        return p.danger;
    }
  }

  Color _fg(RitPalette p) {
    switch (widget.kind) {
      case RitButtonKind.primary:
      case RitButtonKind.danger:
        return RitColors.cream;
      case RitButtonKind.secondary:
      case RitButtonKind.ghost:
        return p.text;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.rit;
    final enabled = widget.onPressed != null;
    final depth = _down ? 1.0 : 5.0;
    final bg = enabled ? _bg(p) : p.surface;
    final fg = enabled ? _fg(p) : p.textDim;
    final h = widget.height < 56 ? 56.0 : widget.height;
    final edge = widget.kind == RitButtonKind.ghost
        ? Border.all(color: p.line, width: 2)
        : null;

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTap: enabled
            ? () {
                HapticFeedback.mediumImpact();
                widget.onPressed!();
              }
            : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          height: h,
          width: widget.expand ? double.infinity : null,
          margin: EdgeInsets.only(top: 5 - depth, bottom: depth),
          padding: EdgeInsets.symmetric(horizontal: widget.iconOnly ? 0 : 12),
          decoration: BoxDecoration(
            color: bg,
            border: edge,
            // زوايا مش متماثلة بالظبط: لمسة "حرفية"
            borderRadius: const BorderRadiusDirectional.only(
              topStart: Radius.circular(18),
              topEnd: Radius.circular(10),
              bottomStart: Radius.circular(10),
              bottomEnd: Radius.circular(18),
            ),
            boxShadow: widget.kind == RitButtonKind.ghost || !enabled
                ? null
                : [
                    BoxShadow(
                        color: Colors.black.withOpacity(p.dark ? 0.55 : 0.25),
                        offset: Offset(0, depth),
                        blurRadius: 0),
                  ],
          ),
          child: Row(
            mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.icon != null) ...[
                RitIcon(widget.icon!, color: fg, size: 28, strokeWidth: 2.6),
                if (!widget.iconOnly) const SizedBox(width: 8),
              ],
              if (!widget.iconOnly)
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: RitText.display(fg, size: widget.fontSize),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
