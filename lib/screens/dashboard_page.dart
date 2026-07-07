import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../utils/constants.dart';
import '../utils/date_helpers.dart';
import '../widgets/summary_card.dart';
import '../widgets/category_icon.dart';

/// The main dashboard showing spending overview.
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Consumer<ExpenseProvider>(
      builder: (context, provider, _) {
        final currency = provider.currency;
        final total = provider.monthlyTotal;
        final budget = provider.totalBudget;
        final topCats = provider.topCategories;
        final recent = provider.recentExpenses;

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          children: [
            // Month selector
            _MonthSelector(provider: provider),
            const SizedBox(height: 20),

            // Summary cards row
            Row(
              children: [
                Expanded(
                  child: SummaryCard(
                    title: 'TOTAL SPENT',
                    value: '$currency${total.toStringAsFixed(0)}',
                    icon: Icons.account_balance_wallet_rounded,
                    iconColor: colors.accent,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: SummaryCard(
                    title: 'BUDGET LEFT',
                    value: budget > 0
                        ? '$currency${(budget - total).clamp(0, double.infinity).toStringAsFixed(0)}'
                        : 'Not set',
                    icon: Icons.savings_rounded,
                    iconColor: total > budget && budget > 0
                        ? colors.danger
                        : colors.success,
                    trailing: budget > 0
                        ? _BudgetHealthDot(progress: provider.overallBudgetProgress)
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Top categories
            if (topCats.isNotEmpty) ...[
              Text(
                'TOP CATEGORIES',
                style: TextStyle(
                  color: colors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 100,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: topCats.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, index) {
                    final entry = topCats[index];
                    final cat = getCategoryByName(entry.key);
                    return Container(
                      width: 130,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            cat.color.withOpacity(0.12),
                            cat.color.withOpacity(0.04),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: cat.color.withOpacity(0.15),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Icon(cat.icon, color: cat.color, size: 22),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                cat.name,
                                style: TextStyle(
                                  color: colors.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                              Text(
                                '$currency${entry.value.toStringAsFixed(0)}',
                                style: TextStyle(
                                  color: colors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Recent transactions
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'RECENT TRANSACTIONS',
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.2,
                  ),
                ),
                Text(
                  '${provider.monthlyExpenses.length} this month',
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (recent.isEmpty)
              _EmptyState()
            else
              ...recent.map((expense) => _RecentItem(
                    expense: expense,
                    currency: currency,
                  )),
          ],
        );
      },
    );
  }
}

class _MonthSelector extends StatelessWidget {
  final ExpenseProvider provider;

  const _MonthSelector({required this.provider});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          onPressed: provider.previousMonth,
          icon: Icon(
            Icons.chevron_left_rounded,
            color: colors.textSecondary,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: BoxDecoration(
            color: colors.bgCard,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            provider.selectedMonthLabel,
            style: TextStyle(
              color: colors.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
        ),
        IconButton(
          onPressed: provider.nextMonth,
          icon: Icon(
            Icons.chevron_right_rounded,
            color: colors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _BudgetHealthDot extends StatelessWidget {
  final double progress;

  const _BudgetHealthDot({required this.progress});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    Color color;
    if (progress >= 1.0) {
      color = colors.danger;
    } else if (progress >= 0.8) {
      color = colors.warning;
    } else {
      color = colors.success;
    }

    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.5),
            blurRadius: 6,
          ),
        ],
      ),
    );
  }
}

class _RecentItem extends StatelessWidget {
  final dynamic expense;
  final String currency;

  const _RecentItem({required this.expense, required this.currency});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final cat = getCategoryByName(expense.category);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.divider.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          CategoryIcon(categoryName: expense.category, size: 38),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.note.isEmpty ? expense.category : expense.note,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  getRelativeDateLabel(expense.date),
                  style: TextStyle(
                    color: colors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '-$currency${expense.amount.toStringAsFixed(2)}',
            style: TextStyle(
              color: colors.accent,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Container(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          Icon(
            Icons.receipt_long_rounded,
            size: 64,
            color: colors.textSecondary.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'No expenses yet',
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap the + button to add your first expense',
            style: TextStyle(
              color: colors.textSecondary.withOpacity(0.6),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
