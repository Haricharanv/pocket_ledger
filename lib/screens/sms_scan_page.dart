import 'package:flutter/material.dart';
import 'package:flutter_sms_inbox/flutter_sms_inbox.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../models/expense.dart';
import '../providers/expense_provider.dart';
import '../services/categorizer.dart';
import '../services/sms_parser.dart';
import '../utils/constants.dart';

class SmsScanPage extends StatefulWidget {
  const SmsScanPage({super.key});

  @override
  State<SmsScanPage> createState() => _SmsScanPageState();
}

class _SmsScanPageState extends State<SmsScanPage>
    with SingleTickerProviderStateMixin {
  final SmsQuery _smsQuery = SmsQuery();

  List<ParsedTransaction> _transactions = [];
  Set<int> _selectedIndices = {};
  bool _isLoading = false;
  bool _permissionDenied = false;
  bool _scanComplete = false;
  String _statusMessage = '';
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _requestPermissionAndScan() async {
    setState(() {
      _isLoading = true;
      _statusMessage = 'Requesting permission…';
      _scanComplete = false;
    });

    final status = await Permission.sms.request();

    if (!status.isGranted) {
      setState(() {
        _isLoading = false;
        _permissionDenied = true;
        _statusMessage = 'SMS permission denied';
      });
      return;
    }

    setState(() {
      _permissionDenied = false;
      _statusMessage = 'Reading SMS messages…';
    });

    try {
      // Read last 500 SMS messages
      final messages = await _smsQuery.querySms(
        kinds: [SmsQueryKind.inbox],
        count: 500,
      );

      setState(() => _statusMessage = 'Parsing transactions…');

      // Convert to raw maps and parse
      final rawMessages = messages
          .where((m) => m.body != null && m.body!.isNotEmpty)
          .map((m) => <String, dynamic>{
                'body': m.body!,
                'sender': m.address ?? '',
                'date': m.date ?? DateTime.now(),
              })
          .toList();

      final parsed = SmsParser.parseAll(rawMessages);

      // Get existing expenses for duplicate detection
      final provider = context.read<ExpenseProvider>();
      final existingKeys = provider.expenses
          .map((e) =>
              '${e.amount.toStringAsFixed(2)}_${e.date.year}-${e.date.month}-${e.date.day}_${e.note.toLowerCase().trim()}')
          .toSet();

      // Filter out duplicates
      final unique = parsed.where((t) => !existingKeys.contains(t.dedupeKey)).toList();

      setState(() => _statusMessage = 'Categorizing ${unique.length} transactions…');

      // Categorize each transaction
      final apiKey = provider.groqApiKey;
      final categorized = <ParsedTransaction>[];

      for (final txn in unique) {
        final category = await Categorizer.categorize(
          merchant: txn.merchant,
          smsBody: txn.rawBody,
          apiKey: apiKey,
        );
        categorized.add(txn.copyWith(suggestedCategory: category));
      }

      setState(() {
        _transactions = categorized;
        _selectedIndices = Set<int>.from(
          List.generate(categorized.length, (i) => i),
        );
        _isLoading = false;
        _scanComplete = true;
        _statusMessage = categorized.isEmpty
            ? 'No new transactions found'
            : 'Found ${categorized.length} transactions';
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _statusMessage = 'Error: ${e.toString()}';
      });
    }
  }

  void _toggleSelection(int index) {
    setState(() {
      if (_selectedIndices.contains(index)) {
        _selectedIndices.remove(index);
      } else {
        _selectedIndices.add(index);
      }
    });
  }

  void _toggleAll() {
    setState(() {
      if (_selectedIndices.length == _transactions.length) {
        _selectedIndices.clear();
      } else {
        _selectedIndices = Set<int>.from(
          List.generate(_transactions.length, (i) => i),
        );
      }
    });
  }

  void _importSelected() {
    final provider = context.read<ExpenseProvider>();
    final expenses = _selectedIndices.map((i) {
      final txn = _transactions[i];
      return Expense(
        id: 'sms_${txn.date.millisecondsSinceEpoch}_${txn.amount.toStringAsFixed(0)}',
        amount: txn.amount,
        category: txn.suggestedCategory ?? 'Other',
        date: txn.date,
        note: txn.merchant,
        source: 'sms',
      );
    }).toList();

    provider.addMultipleExpenses(expenses);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${expenses.length} expenses imported!'),
        action: SnackBarAction(
          label: 'UNDO',
          onPressed: () => provider.undoLastImport(),
        ),
        duration: const Duration(seconds: 5),
      ),
    );

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final currency = context.read<ExpenseProvider>().currency;

    return Scaffold(
      backgroundColor: colors.bgPrimary,
      appBar: AppBar(
        backgroundColor: colors.bgPrimary,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: colors.textPrimary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'SMS Scanner',
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (_scanComplete && _transactions.isNotEmpty)
            TextButton.icon(
              onPressed: _toggleAll,
              icon: Icon(
                _selectedIndices.length == _transactions.length
                    ? Icons.deselect_rounded
                    : Icons.select_all_rounded,
                size: 18,
                color: colors.accent,
              ),
              label: Text(
                _selectedIndices.length == _transactions.length
                    ? 'None'
                    : 'All',
                style: TextStyle(color: colors.accent, fontSize: 13),
              ),
            ),
        ],
      ),
      body: _buildBody(colors, currency),
      bottomNavigationBar: _scanComplete && _selectedIndices.isNotEmpty
          ? _buildImportBar(colors)
          : null,
    );
  }

  Widget _buildBody(AppThemeColors colors, String currency) {
    if (_isLoading) {
      return _buildScanningState(colors);
    }

    if (_permissionDenied) {
      return _buildPermissionDenied(colors);
    }

    if (!_scanComplete) {
      return _buildInitialState(colors);
    }

    if (_transactions.isEmpty) {
      return _buildEmptyState(colors);
    }

    return _buildTransactionList(colors, currency);
  }

  // ──── Initial state: scan prompt ────
  Widget _buildInitialState(AppThemeColors colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Animated icon
            AnimatedBuilder(
              animation: _pulseController,
              builder: (context, child) {
                return Transform.scale(
                  scale: 1.0 + (_pulseController.value * 0.1),
                  child: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          colors.accent.withOpacity(0.2),
                          colors.accent.withOpacity(0.05),
                        ],
                      ),
                    ),
                    child: Icon(
                      Icons.sms_rounded,
                      size: 44,
                      color: colors.accent,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 28),
            Text(
              'Scan SMS Messages',
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'We\'ll read your bank & UPI messages to automatically detect expenses and categorize them for you.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            // Feature chips
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _featureChip(colors, Icons.account_balance_rounded, 'Bank SMS'),
                _featureChip(colors, Icons.payment_rounded, 'UPI Alerts'),
                _featureChip(colors, Icons.auto_awesome_rounded, 'AI Categorize'),
              ],
            ),
            const SizedBox(height: 36),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: _requestPermissionAndScan,
                icon: const Icon(Icons.radar_rounded, size: 22),
                label: const Text(
                  'Start Scanning',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _featureChip(AppThemeColors colors, IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: colors.bgCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.divider.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: colors.accent),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ──── Scanning animation ────
  Widget _buildScanningState(AppThemeColors colors) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 80,
            height: 80,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              valueColor: AlwaysStoppedAnimation(colors.accent),
            ),
          ),
          const SizedBox(height: 28),
          Text(
            _statusMessage,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'This may take a moment…',
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  // ──── Permission denied ────
  Widget _buildPermissionDenied(AppThemeColors colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: colors.warning.withOpacity(0.15),
              ),
              child: Icon(
                Icons.sms_failed_rounded,
                size: 40,
                color: colors.warning,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Permission Required',
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'PocketLedger needs SMS read permission to scan your bank transaction messages. Your messages are processed locally and never sent anywhere.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _requestPermissionAndScan,
                icon: const Icon(Icons.lock_open_rounded),
                label: const Text('Grant Access'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.accent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => openAppSettings(),
              child: Text(
                'Open App Settings',
                style: TextStyle(color: colors.textSecondary, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ──── Empty state ────
  Widget _buildEmptyState(AppThemeColors colors) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inbox_rounded,
              size: 64,
              color: colors.textSecondary.withOpacity(0.3),
            ),
            const SizedBox(height: 20),
            Text(
              'No New Transactions',
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'We couldn\'t find any new bank or UPI transaction messages. All detected transactions may have already been imported.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colors.textSecondary,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            OutlinedButton.icon(
              onPressed: _requestPermissionAndScan,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Scan Again'),
              style: OutlinedButton.styleFrom(
                foregroundColor: colors.accent,
                side: BorderSide(color: colors.accent),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ──── Transaction list ────
  Widget _buildTransactionList(AppThemeColors colors, String currency) {
    return Column(
      children: [
        // Status bar
        Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: colors.accent.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colors.accent.withOpacity(0.2)),
          ),
          child: Row(
            children: [
              Icon(Icons.check_circle_outline_rounded,
                  color: colors.accent, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${_transactions.length} transactions found · ${_selectedIndices.length} selected',
                  style: TextStyle(
                    color: colors.accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              GestureDetector(
                onTap: _requestPermissionAndScan,
                child: Icon(Icons.refresh_rounded,
                    color: colors.accent, size: 20),
              ),
            ],
          ),
        ),
        // List
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            itemCount: _transactions.length,
            itemBuilder: (context, index) {
              return _buildTransactionCard(
                  colors, currency, _transactions[index], index);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionCard(
    AppThemeColors colors,
    String currency,
    ParsedTransaction txn,
    int index,
  ) {
    final isSelected = _selectedIndices.contains(index);
    final category = getCategoryByName(txn.suggestedCategory ?? 'Other');

    return GestureDetector(
      onTap: () => _toggleSelection(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? colors.accent.withOpacity(0.08)
              : colors.bgCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? colors.accent.withOpacity(0.4)
                : colors.divider.withOpacity(0.3),
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            // Checkbox
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? colors.accent : Colors.transparent,
                border: Border.all(
                  color: isSelected ? colors.accent : colors.textSecondary.withOpacity(0.3),
                  width: 2,
                ),
              ),
              child: isSelected
                  ? const Icon(Icons.check_rounded,
                      size: 14, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 12),
            // Category icon
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: category.color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(category.icon, color: category.color, size: 20),
            ),
            const SizedBox(width: 12),
            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    txn.merchant,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: category.color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          category.name,
                          style: TextStyle(
                            color: category.color,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${txn.date.day}/${txn.date.month}/${txn.date.year}',
                        style: TextStyle(
                          color: colors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Amount
            Text(
              '$currency ${txn.amount.toStringAsFixed(txn.amount == txn.amount.roundToDouble() ? 0 : 2)}',
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ──── Import bar ────
  Widget _buildImportBar(AppThemeColors colors) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      decoration: BoxDecoration(
        color: colors.bgCard,
        border: Border(
          top: BorderSide(color: colors.divider.withOpacity(0.3)),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 54,
        child: ElevatedButton.icon(
          onPressed: _selectedIndices.isNotEmpty ? _importSelected : null,
          icon: const Icon(Icons.download_rounded, size: 22),
          label: Text(
            'Import ${_selectedIndices.length} Expense${_selectedIndices.length == 1 ? '' : 's'}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: colors.accent,
            foregroundColor: Colors.white,
            disabledBackgroundColor: colors.bgSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 0,
          ),
        ),
      ),
    );
  }
}
