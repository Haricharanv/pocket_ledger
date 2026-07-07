import 'package:flutter/material.dart';
import '../utils/constants.dart';

/// A linear progress bar for budget tracking.
class BudgetProgress extends StatelessWidget {
  final String category;
  final double spent;
  final double budget;
  final String currencySymbol;

  const BudgetProgress({
    super.key,
    required this.category,
    required this.spent,
    required this.budget,
    required this.currencySymbol,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final progress = budget > 0 ? (spent / budget).clamp(0.0, 1.0) : 0.0;
    final percentage = (progress * 100).toInt();
    final cat = getCategoryByName(category);

    Color progressColor;
    if (progress >= 1.0) {
      progressColor = colors.danger;
    } else if (progress >= 0.8) {
      progressColor = colors.warning;
    } else {
      progressColor = colors.success;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colors.divider.withOpacity(0.3),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: cat.color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(cat.icon, color: cat.color, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  category,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
              Text(
                '$currencySymbol${spent.toStringAsFixed(0)} / $currencySymbol${budget.toStringAsFixed(0)}',
                style: TextStyle(
                  color: progressColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Stack(
            children: [
              // Background bar
              Container(
                height: 6,
                decoration: BoxDecoration(
                  color: colors.divider.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              // Progress bar
              AnimatedContainer(
                duration: const Duration(milliseconds: 600),
                curve: Curves.easeOutCubic,
                height: 6,
                width: MediaQuery.of(context).size.width * progress * 0.7,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      progressColor,
                      progressColor.withOpacity(0.7),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(3),
                  boxShadow: [
                    BoxShadow(
                      color: progressColor.withOpacity(0.4),
                      blurRadius: 6,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              '$percentage%',
              style: TextStyle(
                color: progressColor,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
