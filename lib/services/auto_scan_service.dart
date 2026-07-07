import 'package:flutter_sms_inbox/flutter_sms_inbox.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/expense.dart';
import '../providers/expense_provider.dart';
import '../services/categorizer.dart';
import '../services/sms_parser.dart';

/// Runs a silent, automatic SMS scan on app launch.
///
/// It remembers the timestamp of the last scan so it only processes
/// new messages each time the app opens. Parsed transactions are
/// categorized and added to the provider without any user interaction.
class AutoScanService {
  static const _lastScanKey = 'auto_scan_last_timestamp';

  /// Run auto-scan. Returns the number of new expenses imported.
  /// Returns 0 silently if permission is not granted (no prompt).
  static Future<int> scanAndImport(ExpenseProvider provider) async {
    // Only proceed if SMS permission is already granted (don't prompt).
    final status = await Permission.sms.status;
    if (!status.isGranted) return 0;

    final prefs = await SharedPreferences.getInstance();
    final lastScanMs = prefs.getInt(_lastScanKey) ?? 0;
    final lastScanDate = DateTime.fromMillisecondsSinceEpoch(lastScanMs);

    // Read SMS messages received after the last scan
    final smsQuery = SmsQuery();
    final messages = await smsQuery.querySms(
      kinds: [SmsQueryKind.inbox],
      count: 200,
    );

    // Filter to only messages newer than last scan
    final newMessages = messages
        .where((m) =>
            m.body != null &&
            m.body!.isNotEmpty &&
            (m.date ?? DateTime.now()).isAfter(lastScanDate))
        .map((m) => <String, dynamic>{
              'body': m.body!,
              'sender': m.address ?? '',
              'date': m.date ?? DateTime.now(),
            })
        .toList();

    if (newMessages.isEmpty) {
      // Update timestamp even if nothing found
      await prefs.setInt(
          _lastScanKey, DateTime.now().millisecondsSinceEpoch);
      return 0;
    }

    // Parse transactions
    final parsed = SmsParser.parseAll(newMessages);

    // Deduplicate against existing expenses
    final existingKeys = provider.expenses
        .map((e) =>
            '${e.amount.toStringAsFixed(2)}_${e.date.year}-${e.date.month}-${e.date.day}_${e.note.toLowerCase().trim()}')
        .toSet();

    final unique =
        parsed.where((t) => !existingKeys.contains(t.dedupeKey)).toList();

    if (unique.isEmpty) {
      await prefs.setInt(
          _lastScanKey, DateTime.now().millisecondsSinceEpoch);
      return 0;
    }

    // Categorize each transaction
    final apiKey = provider.groqApiKey;
    final expenses = <Expense>[];

    for (final txn in unique) {
      final category = await Categorizer.categorize(
        merchant: txn.merchant,
        smsBody: txn.rawBody,
        apiKey: apiKey,
      );

      expenses.add(Expense(
        id: 'auto_${txn.date.millisecondsSinceEpoch}_${txn.amount.toStringAsFixed(0)}',
        amount: txn.amount,
        category: category,
        date: txn.date,
        note: txn.merchant,
        source: 'sms',
      ));
    }

    // Bulk import
    provider.addMultipleExpenses(expenses);

    // Update last scan timestamp
    await prefs.setInt(
        _lastScanKey, DateTime.now().millisecondsSinceEpoch);

    return expenses.length;
  }
}
