// filepath: lib/src/presentation/widgets/word_card.dart
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import 'dart:math';

class WordCard extends StatefulWidget {
  final Map<String, dynamic> word;
  final VoidCallback onMovedToStart;
  final VoidCallback onMovedToEnd;
  final VoidCallback onLongPress;
  final bool selectionMode;
  final bool isSelected;
  final ValueChanged<bool?>? onSelected;

  const WordCard({
    super.key,
    required this.word,
    required this.onMovedToStart,
    required this.onMovedToEnd,
    required this.onLongPress,
    this.selectionMode = false,
    this.isSelected = false,
    this.onSelected,
  });

  @override
  State<WordCard> createState() => _WordCardState();
}

class _WordCardState extends State<WordCard> with SingleTickerProviderStateMixin {
  bool _flipped = false;
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    _animation = Tween<double>(begin: 0, end: 1).animate(_controller);
  }

  @override
  void didUpdateWidget(covariant WordCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    // If selection mode turned on, ensure card is not flipped
    if (widget.selectionMode && _flipped) {
      _flipped = false;
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _toggleFlip() {
    if (widget.selectionMode) return; // disable flip in selection mode
    setState(() => _flipped = !_flipped);
    if (_flipped) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  double _dragOffset = 0.0;

  @override
  Widget build(BuildContext context) {
    final text = widget.word['text'] ?? '';
    final translation = widget.word['translation'] ?? '';

    return Stack(
      children: [
        // Background for Swipe Right (Red)
        if (_dragOffset < 0)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.red.shade100,
                borderRadius: BorderRadius.circular(16),
              ),
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: 24),
              child: Icon(Icons.vertical_align_top, color: Colors.red.shade700, size: 32),
            ),
          ),
        // Background for Swipe Left (Green)
        if (_dragOffset > 0)
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.green.shade100,
                borderRadius: BorderRadius.circular(16),
              ),
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.only(left: 24),
              child: Icon(Icons.vertical_align_bottom, color: Colors.green.shade700, size: 32),
            ),
          ),
        
        // Foreground Card
        Transform.translate(
          offset: Offset(_dragOffset, 0),
          child: GestureDetector(
            onTap: _toggleFlip,
            onLongPress: widget.onLongPress,
            onHorizontalDragUpdate: (details) {
              if (widget.selectionMode) return;
              setState(() {
                _dragOffset += details.delta.dx;
              });
            },
            onHorizontalDragEnd: (details) {
              if (widget.selectionMode) return;
              
              if (_dragOffset > 100) {
                // Swipe Right -> Move to Start (Red requested)
                widget.onMovedToStart();
                setState(() => _dragOffset = 0);
              } else if (_dragOffset < -100) {
                // Swipe Left -> Move to End (Green requested)
                widget.onMovedToEnd();
                setState(() => _dragOffset = 0);
              } else {
                // Reset
                setState(() => _dragOffset = 0);
              }
            },
            child: Stack(
              children: [
                AnimatedBuilder(
                  animation: _animation,
                  builder: (context, child) {
                    final angle = _animation.value * pi;
                    final transform = Matrix4.identity()
                      ..setEntry(3, 2, 0.001)
                      ..rotateY(angle);
                    final isFront = _animation.value < 0.5;
                    return Transform(
                      transform: transform,
                      alignment: Alignment.center,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: Theme.of(context).colorScheme.primary.withOpacity(0.08),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            )
                          ],
                          border: Border.all(color: Colors.grey.shade100),
                          gradient: isFront
                              ? LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppColors.primary,
                                    AppColors.secondary,
                                  ],
                                )
                              : LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppColors.white,
                                    AppColors.surface,
                                  ],
                                ),
                        ),
                        child: Stack(
                          children: [
                            if (isFront)
                              Positioned(
                                top: 12,
                                left: 12,
                                child: Icon(
                                  Icons.translate,
                                  size: 16,
                                  color: Colors.white.withOpacity(0.5),
                                ),
                              ),
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: isFront
                                    ? Text(
                                        text,
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.white,
                                          letterSpacing: 0.5,
                                        ),
                                        textAlign: TextAlign.center,
                                      )
                                    : Transform(
                                        alignment: Alignment.center,
                                        transform: Matrix4.identity()..rotateY(pi),
                                        child: Text(
                                          translation,
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.primary,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                // selection checkbox overlay
                if (widget.selectionMode)
                  Positioned(
                    top: 6,
                    right: 6,
                    child: GestureDetector(
                      onTap: () => widget.onSelected?.call(!widget.isSelected),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white, 
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 4,
                            )
                          ]
                        ),
                        child: Icon(
                          widget.isSelected ? Icons.check_circle : Icons.circle_outlined,
                          color: widget.isSelected ? AppColors.primary : Colors.grey.shade400,
                          size: 28,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}