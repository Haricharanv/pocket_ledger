import 'package:flutter/material.dart';

/// Represents an expense category with its display properties.
class ExpenseCategory {
  final String name;
  final String emoji;
  final Color color;
  final IconData icon;

  const ExpenseCategory({
    required this.name,
    required this.emoji,
    required this.color,
    required this.icon,
  });
}

/// All available expense categories.
const List<ExpenseCategory> kCategories = [
  ExpenseCategory(
    name: 'Food',
    emoji: '🍔',
    color: Color(0xFFFF6B6B),
    icon: Icons.fastfood_rounded,
  ),
  ExpenseCategory(
    name: 'Transport',
    emoji: '🚗',
    color: Color(0xFF4ECDC4),
    icon: Icons.directions_car_rounded,
  ),
  ExpenseCategory(
    name: 'Shopping',
    emoji: '🛍️',
    color: Color(0xFF45B7D1),
    icon: Icons.shopping_bag_rounded,
  ),
  ExpenseCategory(
    name: 'Bills',
    emoji: '📄',
    color: Color(0xFF96CEB4),
    icon: Icons.receipt_long_rounded,
  ),
  ExpenseCategory(
    name: 'Entertainment',
    emoji: '🎬',
    color: Color(0xFFDDA0DD),
    icon: Icons.movie_rounded,
  ),
  ExpenseCategory(
    name: 'Health',
    emoji: '💊',
    color: Color(0xFF98D8C8),
    icon: Icons.medical_services_rounded,
  ),
  ExpenseCategory(
    name: 'Education',
    emoji: '📚',
    color: Color(0xFFF7DC6F),
    icon: Icons.school_rounded,
  ),
  ExpenseCategory(
    name: 'Other',
    emoji: '📌',
    color: Color(0xFFBBBBBB),
    icon: Icons.more_horiz_rounded,
  ),
];

/// Look up a category by name.
ExpenseCategory getCategoryByName(String name) {
  return kCategories.firstWhere(
    (c) => c.name == name,
    orElse: () => kCategories.last,
  );
}

/// App color palette — dark theme.
class AppColors {
  static const Color bgPrimary = Color(0xFF0F0F1A);
  static const Color bgCard = Color(0xFF1A1A2E);
  static const Color bgSurface = Color(0xFF16213E);
  static const Color accent = Color(0xFFE94560);
  static const Color accentSecondary = Color(0xFF533483);
  static const Color textPrimary = Color(0xFFEAEAEA);
  static const Color textSecondary = Color(0xFF8B8B9E);
  static const Color success = Color(0xFF00C897);
  static const Color warning = Color(0xFFFFB347);
  static const Color danger = Color(0xFFFF6B6B);
  static const Color divider = Color(0xFF2A2A3E);
}

/// Supported currencies.
class CurrencyOption {
  final String symbol;
  final String name;
  final String code;

  const CurrencyOption({
    required this.symbol,
    required this.name,
    required this.code,
  });
}

const List<CurrencyOption> kCurrencies = [
  CurrencyOption(symbol: '₹', name: 'Indian Rupee', code: 'INR'),
  CurrencyOption(symbol: '\$', name: 'US Dollar', code: 'USD'),
  CurrencyOption(symbol: '€', name: 'Euro', code: 'EUR'),
  CurrencyOption(symbol: '£', name: 'British Pound', code: 'GBP'),
];
