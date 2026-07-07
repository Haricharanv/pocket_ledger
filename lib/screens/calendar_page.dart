import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/expense.dart';
import '../providers/expense_provider.dart';
import '../utils/constants.dart';

/// Calendar view showing daily expense totals in a monthly grid.
class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  int? _selectedDay;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Consumer<ExpenseProvider>(
      builder: (context, provider, _) {
        final month = provider.selectedMonth;
        final year = provider.selectedYear;

        // Get all expenses for this month
        final monthExpenses = provider.monthlyExpenses;

        // Build daily totals map
        final dailyTotals = <int, double>{};
        for (final e in monthExpenses) {
          dailyTotals[e.date.day] = (dailyTotals[e.date.day] ?? 0) + e.amount;
        }

        // Get expenses for selected day
        final selectedDayExpenses = _selectedDay != null
            ? monthExpenses.where((e) => e.date.day == _selectedDay).toList()
            : <Expense>[];

        // Calendar grid data
        final firstDayOfMonth = DateTime(year, month, 1);
        final daysInMonth = DateTime(year, month + 1, 0).day;
        final startWeekday = firstDayOfMonth.weekday % 7; // Sun=0

        final today = DateTime.now();
        final isCurrentMonth = today.month == month && today.year == year;

        return Column(
          children: [
            // ─── Month navigation ───
            _buildMonthHeader(colors, provider),

            // ─── Weekday labels ───
            _buildWeekdayRow(colors),

            // ─── Calendar grid ───
            Expanded(
              child: Column(
                children: [
                  _buildCalendarGrid(
                    colors,
                    provider,
                    daysInMonth,
                    startWeekday,
                    dailyTotals,
                    isCurrentMonth ? today.day : -1,
                  ),
                  const SizedBox(height: 8),

                  // ─── Selected day details ───
                  if (_selectedDay != null)
                    Expanded(
                      child: _buildDayDetails(
                        colors,
                        provider,
                        selectedDayExpenses,
                        month,
                        year,
                      ),
                    )
                  else
                    Expanded(
                      child: _buildNoSelectionHint(colors),
                    ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  // ─── Month Navigation Header ───
  Widget _buildMonthHeader(AppThemeColors colors, ExpenseProvider provider) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            colors.accent.withAlpha(30),
            colors.accentSecondary.withAlpha(20),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              provider.previousMonth();
              setState(() => _selectedDay = null);
            },
            icon: Icon(Icons.chevron_left_rounded,
                color: colors.textPrimary, size: 28),
          ),
          Expanded(
            child: Center(
              child: Text(
                provider.selectedMonthLabel,
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: () {
              provider.nextMonth();
              setState(() => _selectedDay = null);
            },
            icon: Icon(Icons.chevron_right_rounded,
                color: colors.textPrimary, size: 28),
          ),
        ],
      ),
    );
  }

  // ─── Weekday Labels ───
  Widget _buildWeekdayRow(AppThemeColors colors) {
    const days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        children: days.map((d) {
          return Expanded(
            child: Center(
              child: Text(
                d,
                style: TextStyle(
                  color: colors.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─── Calendar Grid ───
  Widget _buildCalendarGrid(
    AppThemeColors colors,
    ExpenseProvider provider,
    int daysInMonth,
    int startWeekday,
    Map<int, double> dailyTotals,
    int todayDay,
  ) {
    final currency = provider.currency;
    final totalCells = startWeekday + daysInMonth;
    final rows = (totalCells / 7).ceil();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        children: List.generate(rows, (row) {
          return Row(
            children: List.generate(7, (col) {
              final cellIndex = row * 7 + col;
              final day = cellIndex - startWeekday + 1;

              if (day < 1 || day > daysInMonth) {
                return Expanded(child: SizedBox(height: 62));
              }

              final spent = dailyTotals[day];
              final isToday = day == todayDay;
              final isSelected = day == _selectedDay;

              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedDay = _selectedDay == day ? null : day;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 62,
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colors.accent.withAlpha(25)
                          : isToday
                              ? colors.accentSecondary.withAlpha(15)
                              : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      border: isSelected
                          ? Border.all(color: colors.accent.withAlpha(100), width: 1.5)
                          : isToday
                              ? Border.all(
                                  color: colors.accent.withAlpha(60), width: 1)
                              : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Day number
                        Text(
                          '$day',
                          style: TextStyle(
                            color: isToday
                                ? colors.accent
                                : isSelected
                                    ? colors.accent
                                    : colors.textPrimary,
                            fontSize: 13,
                            fontWeight: isToday || isSelected
                                ? FontWeight.w700
                                : FontWeight.w500,
                          ),
                        ),
                        if (spent != null) ...[
                          const SizedBox(height: 2),
                          // Expense dot
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: colors.danger,
                            ),
                          ),
                          const SizedBox(height: 1),
                          // Amount
                          Text(
                            _formatCompact(spent, currency),
                            style: TextStyle(
                              color: colors.danger,
                              fontSize: 8.5,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            }),
          );
        }),
      ),
    );
  }

  // ─── Day Details Panel ───
  Widget _buildDayDetails(
    AppThemeColors colors,
    ExpenseProvider provider,
    List<Expense> expenses,
    int month,
    int year,
  ) {
    final currency = provider.currency;
    final total = expenses.fold(0.0, (sum, e) => sum + e.amount);

    final weekdays = [
      '', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'
    ];
    final months = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];

    final date = DateTime(year, month, _selectedDay!);
    final dateLabel =
        '${weekdays[date.weekday]} ${months[month]} $_selectedDay, $year';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.divider.withAlpha(50)),
      ),
      child: Column(
        children: [
          // Date header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: colors.bgSurface,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Icon(Icons.calendar_today_rounded,
                    color: colors.accent, size: 16),
                const SizedBox(width: 8),
                Text(
                  dateLabel,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: colors.danger.withAlpha(25),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$currency ${total.toStringAsFixed(2)}',
                    style: TextStyle(
                      color: colors.danger,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Expense list
          Expanded(
            child: expenses.isEmpty
                ? Center(
                    child: Text(
                      'No expenses on this day',
                      style: TextStyle(
                        color: colors.textSecondary.withAlpha(120),
                        fontSize: 13,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    itemCount: expenses.length,
                    separatorBuilder: (_, __) =>
                        Divider(color: colors.divider.withAlpha(40), height: 1),
                    itemBuilder: (context, index) {
                      final e = expenses[index];
                      final cat = getCategoryByName(e.category);
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: cat.color.withAlpha(30),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(cat.icon,
                                  color: cat.color, size: 18),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    e.note.isNotEmpty ? e.note : e.category,
                                    style: TextStyle(
                                      color: colors.textPrimary,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    e.category,
                                    style: TextStyle(
                                      color: cat.color,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              '$currency ${e.amount.toStringAsFixed(2)}',
                              style: TextStyle(
                                color: colors.danger,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  // ─── No selection hint ───
  Widget _buildNoSelectionHint(AppThemeColors colors) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.touch_app_rounded,
            size: 36,
            color: colors.textSecondary.withAlpha(60),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap a date to see transactions',
            style: TextStyle(
              color: colors.textSecondary.withAlpha(120),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  /// Format amount compactly for calendar cells.
  String _formatCompact(double amount, String currency) {
    if (amount >= 10000) {
      return '$currency${(amount / 1000).toStringAsFixed(1)}k';
    } else if (amount >= 1000) {
      return '$currency${(amount / 1000).toStringAsFixed(1)}k';
    }
    return '$currency${amount.toStringAsFixed(0)}';
  }
}
