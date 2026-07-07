import 'dart:math';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../utils/constants.dart';

class ChartsPage extends StatefulWidget {
  const ChartsPage({super.key});

  @override
  State<ChartsPage> createState() => _ChartsPageState();
}

class _ChartsPageState extends State<ChartsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Consumer<ExpenseProvider>(
      builder: (context, provider, _) {
        return Column(
          children: [
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: colors.bgCard,
                borderRadius: BorderRadius.circular(14),
              ),
              child: TabBar(
                controller: _tabController,
                onTap: (_) => setState(() {}),
                indicator: BoxDecoration(
                  color: colors.accent.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colors.accent, width: 1),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                labelColor: colors.accent,
                unselectedLabelColor: colors.textSecondary,
                labelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                tabs: const [Tab(text: 'Pie'), Tab(text: 'Trend'), Tab(text: 'Budget')],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _PieChartView(provider: provider),
                  _LineChartView(provider: provider),
                  _BarChartView(provider: provider),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PieChartView extends StatelessWidget {
  final ExpenseProvider provider;
  const _PieChartView({required this.provider});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final totals = provider.categoryTotals;
    if (totals.isEmpty) return _ChartEmpty(message: 'Add expenses to see the breakdown');
    final total = totals.values.fold(0.0, (s, v) => s + v);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 80),
      child: Column(
        children: [
          SizedBox(
            height: 240,
            child: PieChart(
              PieChartData(
                sectionsSpace: 3,
                centerSpaceRadius: 50,
                sections: totals.entries.map((entry) {
                  final cat = getCategoryByName(entry.key);
                  final pct = (entry.value / total * 100);
                  return PieChartSectionData(
                    color: cat.color, value: entry.value,
                    title: '${pct.toStringAsFixed(0)}%',
                    titleStyle: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                    radius: 55, titlePositionPercentageOffset: 0.6,
                  );
                }).toList(),
              ),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
            ),
          ),
          const SizedBox(height: 24),
          Expanded(
            child: ListView(
              children: totals.entries.map((entry) {
                final cat = getCategoryByName(entry.key);
                final pct = (entry.value / total * 100);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Container(width: 12, height: 12, decoration: BoxDecoration(color: cat.color, borderRadius: BorderRadius.circular(3))),
                      const SizedBox(width: 10),
                      Expanded(child: Text(cat.name, style: TextStyle(color: colors.textPrimary, fontSize: 14))),
                      Text('${provider.currency}${entry.value.toStringAsFixed(0)}', style: TextStyle(color: colors.textPrimary, fontWeight: FontWeight.w600, fontSize: 14)),
                      const SizedBox(width: 10),
                      SizedBox(width: 40, child: Text('${pct.toStringAsFixed(1)}%', textAlign: TextAlign.right, style: TextStyle(color: colors.textSecondary, fontSize: 12))),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _LineChartView extends StatelessWidget {
  final ExpenseProvider provider;
  const _LineChartView({required this.provider});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final dailyTotals = provider.dailyTotals;
    if (dailyTotals.isEmpty) return _ChartEmpty(message: 'Add expenses to see the spending trend');

    final daysInMonth = DateTime(provider.selectedYear, provider.selectedMonth + 1, 0).day;
    final spots = <FlSpot>[];
    for (int day = 1; day <= daysInMonth; day++) {
      spots.add(FlSpot(day.toDouble(), dailyTotals[day] ?? 0));
    }
    final maxY = dailyTotals.values.fold(0.0, (a, b) => a > b ? a : b);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 80),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Daily Spending', style: TextStyle(color: colors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(provider.selectedMonthLabel, style: TextStyle(color: colors.textSecondary, fontSize: 12)),
          const SizedBox(height: 24),
          Expanded(
            child: LineChart(
              LineChartData(
                gridData: FlGridData(show: true, drawVerticalLine: false, horizontalInterval: maxY > 0 ? maxY / 4 : 1,
                  getDrawingHorizontalLine: (value) => FlLine(color: colors.divider.withOpacity(0.3), strokeWidth: 1)),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 50,
                    getTitlesWidget: (value, meta) => Text('${provider.currency}${value.toInt()}', style: TextStyle(color: colors.textSecondary, fontSize: 10)))),
                  bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, interval: 5,
                    getTitlesWidget: (value, meta) => Text('${value.toInt()}', style: TextStyle(color: colors.textSecondary, fontSize: 10)))),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots, isCurved: true, curveSmoothness: 0.3,
                    color: colors.accent, barWidth: 2.5,
                    dotData: FlDotData(show: true,
                      getDotPainter: (spot, percent, bar, index) {
                        if (spot.y > 0) return FlDotCirclePainter(radius: 3, color: colors.accent, strokeWidth: 1.5, strokeColor: colors.bgPrimary);
                        return FlDotCirclePainter(radius: 0, color: Colors.transparent, strokeWidth: 0, strokeColor: Colors.transparent);
                      }),
                    belowBarData: BarAreaData(show: true,
                      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                        colors: [colors.accent.withOpacity(0.25), colors.accent.withOpacity(0.0)])),
                  ),
                ],
                minY: 0,
              ),
              duration: const Duration(milliseconds: 600), curve: Curves.easeOutCubic,
            ),
          ),
        ],
      ),
    );
  }
}

class _BarChartView extends StatelessWidget {
  final ExpenseProvider provider;
  const _BarChartView({required this.provider});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final budgets = provider.budgets;
    final catTotals = provider.categoryTotals;
    if (budgets.isEmpty) return _ChartEmpty(message: 'Set budgets in Settings to see this chart');

    final categories = budgets.keys.toList();
    final maxVal = [...budgets.values, ...catTotals.values].fold(0.0, (a, b) => max(a, b));

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 80),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Budget vs Actual', style: TextStyle(color: colors.textPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Row(children: [
            _LegendDot(color: colors.accent, label: 'Spent'),
            const SizedBox(width: 16),
            _LegendDot(color: colors.success, label: 'Budget'),
          ]),
          const SizedBox(height: 24),
          Expanded(
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround, maxY: maxVal * 1.2,
                barGroups: List.generate(categories.length, (i) {
                  final cat = categories[i];
                  final spent = catTotals[cat] ?? 0;
                  final budget = budgets[cat] ?? 0;
                  return BarChartGroupData(x: i, barRods: [
                    BarChartRodData(toY: spent, color: spent > budget ? colors.danger : colors.accent, width: 12,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(4))),
                    BarChartRodData(toY: budget, color: colors.success.withOpacity(0.5), width: 12,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(4))),
                  ]);
                }),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 50,
                    getTitlesWidget: (value, meta) => Text('${provider.currency}${value.toInt()}', style: TextStyle(color: colors.textSecondary, fontSize: 9)))),
                  bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true,
                    getTitlesWidget: (value, meta) {
                      final idx = value.toInt();
                      if (idx < 0 || idx >= categories.length) return const SizedBox();
                      final cat = getCategoryByName(categories[idx]);
                      return Padding(padding: const EdgeInsets.only(top: 8), child: Icon(cat.icon, color: cat.color, size: 18));
                    })),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: FlGridData(show: true, drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) => FlLine(color: colors.divider.withOpacity(0.3), strokeWidth: 1)),
                borderData: FlBorderData(show: false),
              ),
              duration: const Duration(milliseconds: 600), curve: Curves.easeOutCubic,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
      const SizedBox(width: 6),
      Text(label, style: TextStyle(color: colors.textSecondary, fontSize: 12)),
    ]);
  }
}

class _ChartEmpty extends StatelessWidget {
  final String message;
  const _ChartEmpty({required this.message});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(Icons.bar_chart_rounded, size: 64, color: colors.textSecondary.withOpacity(0.3)),
      const SizedBox(height: 16),
      Text(message, style: TextStyle(color: colors.textSecondary, fontSize: 14), textAlign: TextAlign.center),
    ]));
  }
}
