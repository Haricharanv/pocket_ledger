import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../utils/constants.dart';
import '../widgets/expense_card.dart';
import '../widgets/add_expense_dialog.dart';

/// Full expense list with category filters and swipe-to-delete.
class ExpensesPage extends StatefulWidget {
  const ExpensesPage({super.key});

  @override
  State<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends State<ExpensesPage> {
  String? _selectedFilter;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Consumer<ExpenseProvider>(
      builder: (context, provider, _) {
        var expenses = provider.monthlyExpenses;

        // Apply category filter
        if (_selectedFilter != null) {
          expenses = expenses
              .where((e) => e.category == _selectedFilter)
              .toList();
        }

        return Column(
          children: [
            // Filter chips
            SizedBox(
              height: 50,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _FilterChip(
                    label: 'All',
                    isSelected: _selectedFilter == null,
                    onTap: () => setState(() => _selectedFilter = null),
                  ),
                  ...kCategories.map((cat) => _FilterChip(
                        label: cat.name,
                        color: cat.color,
                        icon: cat.icon,
                        isSelected: _selectedFilter == cat.name,
                        onTap: () =>
                            setState(() => _selectedFilter = cat.name),
                      )),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // Expense count
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${expenses.length} expense${expenses.length != 1 ? 's' : ''}',
                    style: TextStyle(
                      color: colors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    'Swipe left to delete',
                    style: TextStyle(
                      color: colors.textSecondary.withOpacity(0.5),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),

            // Expense list
            Expanded(
              child: expenses.isEmpty
                  ? _EmptyFilterState(filter: _selectedFilter)
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                      itemCount: expenses.length,
                      itemBuilder: (context, index) {
                        final expense = expenses[index];
                        return ExpenseCard(
                          expense: expense,
                          currencySymbol: provider.currency,
                          onDelete: () => provider.deleteExpense(expense.id),
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (_) => AddExpenseDialog(
                                existingExpense: expense,
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final Color? color;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    this.color,
    this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? (color ?? colors.accent).withOpacity(0.2)
              : colors.bgCard,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? (color ?? colors.accent)
                : colors.divider.withOpacity(0.3),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 14,
                color: isSelected
                    ? (color ?? colors.accent)
                    : colors.textSecondary,
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: TextStyle(
                color: isSelected
                    ? (color ?? colors.accent)
                    : colors.textSecondary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyFilterState extends StatelessWidget {
  final String? filter;

  const _EmptyFilterState({this.filter});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off_rounded,
            size: 56,
            color: colors.textSecondary.withOpacity(0.3),
          ),
          const SizedBox(height: 16),
          Text(
            filter != null
                ? 'No $filter expenses this month'
                : 'No expenses this month',
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}
