import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/expense.dart';
import '../utils/constants.dart';

/// Central state manager for all expense data.
/// Uses ChangeNotifier so Provider can rebuild widgets reactively.
class ExpenseProvider extends ChangeNotifier {
  List<Expense> _expenses = [];
  Map<String, double> _budgets = {};
  String _currency = '₹';
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;
  String _groqApiKey = ''; // TODO: Enter your Groq API Key here
  List<String> _lastImportedIds = [];

  // ──── Getters ────

  List<Expense> get expenses => List.unmodifiable(_expenses);
  Map<String, double> get budgets => Map.unmodifiable(_budgets);
  String get currency => _currency;
  int get selectedMonth => _selectedMonth;
  int get selectedYear => _selectedYear;
  String get groqApiKey => _groqApiKey;

  /// Expenses filtered to the selected month.
  List<Expense> get monthlyExpenses {
    return _expenses.where((e) {
      return e.date.month == _selectedMonth && e.date.year == _selectedYear;
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Total spent in the selected month.
  double get monthlyTotal {
    return monthlyExpenses.fold(0.0, (sum, e) => sum + e.amount);
  }

  /// Spending breakdown by category for selected month.
  Map<String, double> get categoryTotals {
    final totals = <String, double>{};
    for (final e in monthlyExpenses) {
      totals[e.category] = (totals[e.category] ?? 0) + e.amount;
    }
    return totals;
  }

  /// Daily spending for the selected month (for line chart).
  Map<int, double> get dailyTotals {
    final totals = <int, double>{};
    for (final e in monthlyExpenses) {
      totals[e.date.day] = (totals[e.date.day] ?? 0) + e.amount;
    }
    return totals;
  }

  /// Overall budget health: total spent vs total budgeted.
  double get overallBudgetProgress {
    final totalBudget =
        _budgets.values.fold(0.0, (sum, b) => sum + b);
    if (totalBudget == 0) return 0;
    return (monthlyTotal / totalBudget).clamp(0.0, 1.5);
  }

  /// Budget progress for a specific category (0.0 to 1.0+).
  double budgetProgress(String category) {
    final budget = _budgets[category];
    if (budget == null || budget == 0) return 0;
    final spent = categoryTotals[category] ?? 0;
    return spent / budget;
  }

  /// Top spending categories (sorted by amount descending).
  List<MapEntry<String, double>> get topCategories {
    final entries = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries.take(4).toList();
  }

  /// Recent expenses (last 5).
  List<Expense> get recentExpenses {
    final sorted = List<Expense>.from(_expenses)
      ..sort((a, b) => b.date.compareTo(a.date));
    return sorted.take(5).toList();
  }

  /// Total budget across all categories.
  double get totalBudget {
    return _budgets.values.fold(0.0, (sum, b) => sum + b);
  }

  // ──── Month Navigation ────

  void nextMonth() {
    if (_selectedMonth == 12) {
      _selectedMonth = 1;
      _selectedYear++;
    } else {
      _selectedMonth++;
    }
    notifyListeners();
  }

  void previousMonth() {
    if (_selectedMonth == 1) {
      _selectedMonth = 12;
      _selectedYear--;
    } else {
      _selectedMonth--;
    }
    notifyListeners();
  }

  String get selectedMonthLabel {
    final months = [
      '', 'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[_selectedMonth]} $_selectedYear';
  }

  // ──── CRUD Operations ────

  void addExpense(Expense expense) {
    _expenses.add(expense);
    // Auto-navigate to the expense's month so the user sees it immediately
    _selectedMonth = expense.date.month;
    _selectedYear = expense.date.year;
    _saveToStorage();
    notifyListeners();
  }

  void editExpense(String id, Expense updated) {
    final index = _expenses.indexWhere((e) => e.id == id);
    if (index != -1) {
      _expenses[index] = updated;
      _saveToStorage();
      notifyListeners();
    }
  }

  void deleteExpense(String id) {
    _expenses.removeWhere((e) => e.id == id);
    _saveToStorage();
    notifyListeners();
  }

  // ──── Bulk Import ────

  /// Add multiple expenses at once (for SMS import).
  void addMultipleExpenses(List<Expense> expenses) {
    _lastImportedIds = expenses.map((e) => e.id).toList();
    _expenses.addAll(expenses);
    if (expenses.isNotEmpty) {
      _selectedMonth = expenses.first.date.month;
      _selectedYear = expenses.first.date.year;
    }
    _saveToStorage();
    notifyListeners();
  }

  /// Undo the last bulk import.
  void undoLastImport() {
    if (_lastImportedIds.isEmpty) return;
    _expenses.removeWhere((e) => _lastImportedIds.contains(e.id));
    _lastImportedIds.clear();
    _saveToStorage();
    notifyListeners();
  }

  // ──── Budget Operations ────

  void setBudget(String category, double amount) {
    _budgets[category] = amount;
    _saveToStorage();
    notifyListeners();
  }

  void removeBudget(String category) {
    _budgets.remove(category);
    _saveToStorage();
    notifyListeners();
  }

  // ──── Currency ────

  void setCurrency(String symbol) {
    _currency = symbol;
    _saveToStorage();
    notifyListeners();
  }

  // ──── Persistence ────

  Future<void> loadFromStorage() async {
    final prefs = await SharedPreferences.getInstance();

    // Load expenses
    final expensesJson = prefs.getString('expenses');
    if (expensesJson != null) {
      final List<dynamic> decoded = jsonDecode(expensesJson);
      _expenses = decoded.map((e) => Expense.fromJson(e)).toList();
    }

    // Load budgets
    final budgetsJson = prefs.getString('budgets');
    if (budgetsJson != null) {
      final Map<String, dynamic> decoded = jsonDecode(budgetsJson);
      _budgets = decoded.map((k, v) => MapEntry(k, (v as num).toDouble()));
    }

    // Load currency
    _currency = prefs.getString('currency') ?? '₹';

    // Load Groq API key
    final savedKey = prefs.getString('groq_api_key');
    if (savedKey != null) {
      _groqApiKey = savedKey;
    }

    notifyListeners();
  }

  Future<void> _saveToStorage() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'expenses',
      jsonEncode(_expenses.map((e) => e.toJson()).toList()),
    );
    await prefs.setString('budgets', jsonEncode(_budgets));
    await prefs.setString('currency', _currency);
    await prefs.setString('groq_api_key', _groqApiKey);
  }

  // ──── Groq API Key ────

  void setGroqApiKey(String key) {
    _groqApiKey = key;
    _saveToStorage();
    notifyListeners();
  }

  // ──── Sample Data for Demo ────

  void loadSampleData() {
    final random = Random();
    final now = DateTime.now();
    final categories = kCategories.map((c) => c.name).toList();

    final sampleNotes = {
      'Food': ['Lunch at canteen', 'Dinner', 'Snacks', 'Coffee', 'Groceries', 'Biryani', 'Dosa'],
      'Transport': ['Auto to college', 'Bus pass', 'Fuel', 'Ola ride', 'Metro card'],
      'Shopping': ['New shirt', 'Amazon order', 'Books', 'Phone case', 'Flipkart'],
      'Bills': ['Electricity bill', 'WiFi recharge', 'Phone recharge', 'Water bill'],
      'Entertainment': ['Movie tickets', 'Netflix', 'Spotify', 'Gaming'],
      'Health': ['Medicine', 'Doctor visit', 'Gym membership', 'Vitamins'],
      'Education': ['Course fee', 'Udemy course', 'Stationery', 'Print notes'],
      'Other': ['Gift for friend', 'Donation', 'Laundry', 'Miscellaneous'],
    };

    _expenses.clear();

    // Generate 40 sample expenses over the last 35 days
    for (int i = 0; i < 40; i++) {
      final daysAgo = random.nextInt(35);
      final date = now.subtract(Duration(days: daysAgo));
      final category = categories[random.nextInt(categories.length)];
      final notes = sampleNotes[category] ?? ['Misc'];
      final note = notes[random.nextInt(notes.length)];

      double amount;
      switch (category) {
        case 'Food':
          amount = 50 + random.nextInt(400).toDouble();
          break;
        case 'Transport':
          amount = 20 + random.nextInt(300).toDouble();
          break;
        case 'Shopping':
          amount = 200 + random.nextInt(2000).toDouble();
          break;
        case 'Bills':
          amount = 100 + random.nextInt(1500).toDouble();
          break;
        case 'Entertainment':
          amount = 100 + random.nextInt(500).toDouble();
          break;
        case 'Health':
          amount = 50 + random.nextInt(800).toDouble();
          break;
        case 'Education':
          amount = 100 + random.nextInt(1000).toDouble();
          break;
        default:
          amount = 50 + random.nextInt(500).toDouble();
      }

      _expenses.add(Expense(
        id: 'sample_$i',
        amount: amount,
        category: category,
        date: date,
        note: note,
        createdAt: date,
      ));
    }

    // Set sample budgets
    _budgets = {
      'Food': 5000,
      'Transport': 2000,
      'Shopping': 3000,
      'Bills': 3000,
      'Entertainment': 1500,
      'Health': 2000,
      'Education': 2000,
      'Other': 1000,
    };

    _saveToStorage();
    notifyListeners();
  }

  /// Clear all data.
  void clearAllData() {
    _expenses.clear();
    _budgets.clear();
    _saveToStorage();
    notifyListeners();
  }

  /// Generate CSV string from expenses.
  String exportToCsv() {
    final buffer = StringBuffer();
    buffer.writeln('Date,Category,Amount,Note');
    final sorted = List<Expense>.from(_expenses)
      ..sort((a, b) => b.date.compareTo(a.date));
    for (final e in sorted) {
      final dateStr = '${e.date.year}-${e.date.month.toString().padLeft(2, '0')}-${e.date.day.toString().padLeft(2, '0')}';
      final noteEscaped = e.note.replaceAll(',', ';');
      buffer.writeln('$dateStr,${e.category},${e.amount.toStringAsFixed(2)},$noteEscaped');
    }
    return buffer.toString();
  }
}
