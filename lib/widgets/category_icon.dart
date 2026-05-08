import 'package:flutter/material.dart';
import '../utils/constants.dart';

/// Displays a category icon with its colored badge.
class CategoryIcon extends StatelessWidget {
  final String categoryName;
  final double size;

  const CategoryIcon({
    super.key,
    required this.categoryName,
    this.size = 42,
  });

  @override
  Widget build(BuildContext context) {
    final category = getCategoryByName(categoryName);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: category.color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        category.icon,
        color: category.color,
        size: size * 0.52,
      ),
    );
  }
}
