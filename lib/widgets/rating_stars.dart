import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class RatingStars extends StatelessWidget {
  final double rating;
  final double size;
  final ValueChanged<int>? onRate;

  RatingStars({required this.rating, this.size = 16, this.onRate, super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final filled = index < rating.round();
        final star = Icon(
          filled ? Icons.star_rounded : Icons.star_border_rounded,
          size: size,
          color: AppColors.gold,
        );
        if (onRate == null) return star;
        return GestureDetector(
          onTap: () => onRate!(index + 1),
          child: star,
        );
      }),
    );
  }
}
