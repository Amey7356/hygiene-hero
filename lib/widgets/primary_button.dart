import 'package:flutter/material.dart';

import '../config/dimens.dart';

/// Primary button widget with loading state and accessibility support.
/// 
/// Features:
/// - Minimum touch target size (52dp) for accessibility
/// - Loading indicator when processing
/// - Semantic labels for screen readers
/// - Consistent styling with app theme
/// - Scale animation on press
/// - Responsive sizing
class PrimaryButton extends StatefulWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final String? semanticLabel;

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    _scaleController.forward();
  }

  void _handleTapUp(TapUpDetails details) {
    _scaleController.reverse();
    widget.onPressed?.call();
  }

  void _handleTapCancel() {
    _scaleController.reverse();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.semanticLabel ?? widget.label,
      button: true,
      enabled: !widget.isLoading && widget.onPressed != null,
      child: GestureDetector(
        onTapDown: widget.onPressed != null && !widget.isLoading ? _handleTapDown : null,
        onTapUp: widget.onPressed != null && !widget.isLoading ? _handleTapUp : null,
        onTapCancel: widget.onPressed != null && !widget.isLoading ? _handleTapCancel : null,
        child: ScaleTransition(
          scale: _scaleAnimation,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              minimumSize: Size.fromHeight(AppDimens.minTouchTarget + 4), // 52dp
              padding: EdgeInsets.symmetric(
                horizontal: MediaQuery.of(context).size.width > 360 ? 24 : 16,
                vertical: 16,
              ),
            ),
            onPressed: widget.isLoading ? null : widget.onPressed,
            icon: widget.isLoading
                ? SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : Icon(widget.icon ?? Icons.arrow_forward_rounded),
            label: Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    );
  }
}
