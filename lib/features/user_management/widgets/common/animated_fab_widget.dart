import 'package:flutter/material.dart';

/// Animated FloatingActionButton widget that shows/hides edit button
/// when an item is selected, similar to role management
class AnimatedFabWidget extends StatelessWidget {
  final bool isItemSelected;
  final VoidCallback onAddPressed;
  final VoidCallback? onEditPressed;
  final String addTooltip;
  final String? editTooltip;
  final AnimationController? animationController;
  final Animation<double>? slideAnimation;
  final Animation<double>? fadeAnimation;

  const AnimatedFabWidget({
    super.key,
    required this.isItemSelected,
    required this.onAddPressed,
    this.onEditPressed,
    required this.addTooltip,
    this.editTooltip,
    this.animationController,
    this.slideAnimation,
    this.fadeAnimation,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Edit button - animated when item is selected
        if (isItemSelected && onEditPressed != null)
          AnimatedBuilder(
            animation: animationController!,
            builder: (context, child) {
              return Transform.translate(
                offset: Offset(0, slideAnimation?.value ?? 0),
                child: FadeTransition(
                  opacity: fadeAnimation ?? AlwaysStoppedAnimation(0.0),
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.8, end: 1.0).animate(
                      CurvedAnimation(
                        parent: animationController!,
                        curve: Curves.easeOutBack,
                      ),
                    ),
                    child: FloatingActionButton(
                      onPressed: onEditPressed,
                      backgroundColor: Colors.orange,
                      foregroundColor: Colors.white,
                      heroTag: "edit_button",
                      tooltip: editTooltip ?? 'Edit',
                      child: const Icon(Icons.edit),
                    ),
                  ),
                ),
              );
            },
          ),

        // Spacing between buttons
        if (isItemSelected && onEditPressed != null) const SizedBox(height: 16),

        // Main Add button - always visible
        FloatingActionButton(
          onPressed: onAddPressed,
          backgroundColor: Theme.of(context).colorScheme.primary,
          foregroundColor: Colors.white,
          heroTag: "add_button",
          tooltip: addTooltip,
          child: const Icon(Icons.add),
        ),
      ],
    );
  }
}
