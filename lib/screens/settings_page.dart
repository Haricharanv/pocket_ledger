import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/expense_provider.dart';
import '../providers/theme_provider.dart';
import '../utils/constants.dart';
import '../widgets/budget_progress.dart';
import 'sms_scan_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return Consumer<ExpenseProvider>(
      builder: (context, provider, _) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
          children: [
            // Theme toggle
            _SectionTitle(title: 'APPEARANCE'),
            const SizedBox(height: 10),
            Consumer<ThemeProvider>(
              builder: (context, themeProvider, _) {
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.bgCard,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: colors.divider.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: colors.accent.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          themeProvider.isDarkMode
                              ? Icons.dark_mode_rounded
                              : Icons.light_mode_rounded,
                          color: colors.accent,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Dark Mode',
                              style: TextStyle(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w500,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              themeProvider.isDarkMode
                                  ? 'Dark theme active'
                                  : 'Light theme active',
                              style: TextStyle(
                                color: colors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: themeProvider.isDarkMode,
                        onChanged: (_) => themeProvider.toggleTheme(),
                        activeColor: colors.accent,
                        activeTrackColor: colors.accent.withOpacity(0.3),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 28),

            // Currency selector
            _SectionTitle(title: 'CURRENCY'),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: colors.bgCard, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: kCurrencies.map((c) {
                  final isSelected = provider.currency == c.symbol;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => provider.setCurrency(c.symbol),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: isSelected ? colors.accent.withOpacity(0.2) : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                          border: isSelected ? Border.all(color: colors.accent, width: 1) : null,
                        ),
                        child: Column(children: [
                          Text(c.symbol, style: TextStyle(fontSize: 20, color: isSelected ? colors.accent : colors.textSecondary)),
                          const SizedBox(height: 4),
                          Text(c.code, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: isSelected ? colors.accent : colors.textSecondary)),
                        ]),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 28),

            // Budget management
            _SectionTitle(title: 'MONTHLY BUDGETS'),
            const SizedBox(height: 10),
            ...kCategories.map((cat) {
              final budget = provider.budgets[cat.name] ?? 0;
              final spent = provider.categoryTotals[cat.name] ?? 0;
              return GestureDetector(
                onTap: () => _showBudgetDialog(context, provider, cat.name, budget),
                child: budget > 0
                    ? BudgetProgress(category: cat.name, spent: spent, budget: budget, currencySymbol: provider.currency)
                    : Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: colors.bgCard, borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: colors.divider.withOpacity(0.3)),
                        ),
                        child: Row(children: [
                          Icon(cat.icon, color: cat.color.withOpacity(0.5), size: 20),
                          const SizedBox(width: 10),
                          Text(cat.name, style: TextStyle(color: colors.textSecondary, fontSize: 14)),
                          const Spacer(),
                          Text('Tap to set budget', style: TextStyle(color: colors.textSecondary.withOpacity(0.5), fontSize: 12)),
                          const SizedBox(width: 6),
                          Icon(Icons.add_rounded, color: colors.textSecondary.withOpacity(0.5), size: 18),
                        ]),
                      ),
              );
            }),
            const SizedBox(height: 28),

            // SMS Import
            _SectionTitle(title: 'SMS IMPORT'),
            const SizedBox(height: 10),
            _ActionTile(
              icon: Icons.sms_rounded, iconColor: colors.accent,
              title: 'Scan SMS for Expenses', subtitle: 'Auto-detect bank & UPI transactions',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SmsScanPage()),
                );
              },
            ),
            _ActionTile(
              icon: Icons.auto_awesome_rounded, iconColor: const Color(0xFFF7DC6F),
              title: 'Groq API Key',
              subtitle: provider.groqApiKey.isEmpty
                  ? 'Not set — keyword categorization only'
                  : 'Key configured ✓',
              onTap: () => _showApiKeyDialog(context, provider),
            ),
            const SizedBox(height: 28),

            // Actions
            _SectionTitle(title: 'DATA'),
            const SizedBox(height: 10),
            _ActionTile(
              icon: Icons.download_rounded, iconColor: colors.success,
              title: 'Load Sample Data', subtitle: 'Populate with demo expenses',
              onTap: () { provider.loadSampleData(); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sample data loaded!'))); },
            ),
            _ActionTile(
              icon: Icons.file_download_outlined, iconColor: const Color(0xFF45B7D1),
              title: 'Export to CSV', subtitle: 'Download expense data',
              onTap: () {
                final csv = provider.exportToCsv();
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('CSV generated (${provider.expenses.length} entries)')));
              },
            ),
            _ActionTile(
              icon: Icons.delete_forever_rounded, iconColor: colors.danger,
              title: 'Clear All Data', subtitle: 'Delete all expenses and budgets',
              onTap: () => _showClearConfirmation(context, provider),
            ),
            const SizedBox(height: 28),

            // About
            _SectionTitle(title: 'ABOUT'),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: colors.bgCard, borderRadius: BorderRadius.circular(14)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('PocketLedger', style: TextStyle(color: colors.textPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('Expense Manager with Charts', style: TextStyle(color: colors.textSecondary, fontSize: 13)),
                const SizedBox(height: 12),
                Text('Version 1.0.0', style: TextStyle(color: colors.textSecondary.withOpacity(0.5), fontSize: 12)),
                const SizedBox(height: 4),
                Text('MAD Lab SEE — MCA221IA', style: TextStyle(color: colors.textSecondary.withOpacity(0.5), fontSize: 12)),
              ]),
            ),
          ],
        );
      },
    );
  }

  void _showBudgetDialog(BuildContext context, ExpenseProvider provider, String category, double currentBudget) {
    final colors = AppColors.of(context);
    final controller = TextEditingController(text: currentBudget > 0 ? currentBudget.toStringAsFixed(0) : '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Set Budget for $category', style: TextStyle(color: colors.textPrimary, fontSize: 18)),
        content: TextField(
          controller: controller, autofocus: true,
          keyboardType: TextInputType.number,
          style: TextStyle(color: colors.textPrimary, fontSize: 20, fontWeight: FontWeight.w700),
          decoration: InputDecoration(
            prefixText: '${provider.currency} ',
            prefixStyle: TextStyle(color: colors.accent, fontSize: 20, fontWeight: FontWeight.w700),
            hintText: '0', hintStyle: TextStyle(color: colors.textSecondary.withOpacity(0.3)),
            filled: true, fillColor: colors.bgSurface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
        actions: [
          if (currentBudget > 0)
            TextButton(
              onPressed: () { provider.removeBudget(category); Navigator.of(ctx).pop(); },
              style: TextButton.styleFrom(foregroundColor: colors.danger),
              child: const Text('Remove'),
            ),
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final amount = double.tryParse(controller.text);
              if (amount != null && amount > 0) { provider.setBudget(category, amount); Navigator.of(ctx).pop(); }
            },
            style: TextButton.styleFrom(foregroundColor: colors.accent),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showClearConfirmation(BuildContext context, ExpenseProvider provider) {
    final colors = AppColors.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Clear All Data?', style: TextStyle(color: colors.textPrimary)),
        content: Text('This will permanently delete all expenses and budgets. This action cannot be undone.', style: TextStyle(color: colors.textSecondary)),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          TextButton(
            onPressed: () { provider.clearAllData(); Navigator.of(ctx).pop(); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('All data cleared'))); },
            style: TextButton.styleFrom(foregroundColor: colors.danger),
            child: const Text('Delete Everything'),
          ),
        ],
      ),
    );
  }

  void _showApiKeyDialog(BuildContext context, ExpenseProvider provider) {
    final colors = AppColors.of(context);
    final controller = TextEditingController(text: provider.groqApiKey);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: colors.bgCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Groq API Key', style: TextStyle(color: colors.textPrimary, fontSize: 18)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter your Groq API key for AI-powered expense categorization. Without it, keyword-based matching will be used.',
              style: TextStyle(color: colors.textSecondary, fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              autofocus: true,
              obscureText: true,
              style: TextStyle(color: colors.textPrimary, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Paste your API key here',
                hintStyle: TextStyle(color: colors.textSecondary.withOpacity(0.4)),
                filled: true,
                fillColor: colors.bgSurface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                prefixIcon: Icon(Icons.key_rounded, color: colors.accent, size: 20),
              ),
            ),
          ],
        ),
        actions: [
          if (provider.groqApiKey.isNotEmpty)
            TextButton(
              onPressed: () { provider.setGroqApiKey(''); Navigator.of(ctx).pop(); },
              style: TextButton.styleFrom(foregroundColor: colors.danger),
              child: const Text('Remove'),
            ),
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              provider.setGroqApiKey(controller.text.trim());
              Navigator.of(ctx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('API key saved!')),
              );
            },
            style: TextButton.styleFrom(foregroundColor: colors.accent),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Text(title, style: TextStyle(color: colors.textSecondary, fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 1.2));
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionTile({required this.icon, required this.iconColor, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: colors.bgCard, borderRadius: BorderRadius.circular(14), border: Border.all(color: colors.divider.withOpacity(0.3))),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: iconColor.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(color: colors.textPrimary, fontWeight: FontWeight.w500, fontSize: 14)),
            Text(subtitle, style: TextStyle(color: colors.textSecondary, fontSize: 12)),
          ])),
          Icon(Icons.chevron_right_rounded, color: colors.textSecondary, size: 20),
        ]),
      ),
    );
  }
}
