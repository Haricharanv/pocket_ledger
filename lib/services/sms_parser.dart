/// Parsed transaction data extracted from an SMS message.
class ParsedTransaction {
  final double amount;
  final String merchant;
  final DateTime date;
  final String rawBody;
  final String senderAddress;
  final String? suggestedCategory;

  ParsedTransaction({
    required this.amount,
    required this.merchant,
    required this.date,
    required this.rawBody,
    required this.senderAddress,
    this.suggestedCategory,
  });

  ParsedTransaction copyWith({String? suggestedCategory}) {
    return ParsedTransaction(
      amount: amount,
      merchant: merchant,
      date: date,
      rawBody: rawBody,
      senderAddress: senderAddress,
      suggestedCategory: suggestedCategory ?? this.suggestedCategory,
    );
  }

  /// Unique key for duplicate detection (amount + date-day + merchant lowercase).
  String get dedupeKey =>
      '${amount.toStringAsFixed(2)}_${date.year}-${date.month}-${date.day}_${merchant.toLowerCase().trim()}';
}

/// Service that extracts transaction data from raw SMS body text.
class SmsParser {
  // ──── Amount patterns ────
  // Matches: Rs.250, Rs 1,500.00, INR 1500, ₹250, Rs.1,23,456.78
  static final _amountPatterns = [
    RegExp(r'(?:Rs\.?|INR|₹)\s*([\d,]+(?:\.\d{1,2})?)', caseSensitive: false),
    RegExp(
      r'(?:amount|amt)\s*(?:of\s+)?(?:Rs\.?|INR|₹)?\s*([\d,]+(?:\.\d{1,2})?)',
      caseSensitive: false,
    ),
  ];

  // ──── Debit indicators ────
  static final _debitKeywords = RegExp(
    r'(?:debited|deducted|spent|paid|sent|withdrawn|purchase|payment|txn|transferred|trf|dr\b)',
    caseSensitive: false,
  );

  // ──── Credit indicators (skip these) ────
  static final _creditKeywords = RegExp(
    r'(?:credited|received|refund|cashback|cr\b|deposit)',
    caseSensitive: false,
  );

  // ──── OTP / Promo filter ────
  static final _skipPatterns = RegExp(
    r'(?:OTP|one.?time.?password|verification.?code|promo|offer|win|congratulations|dear\s+customer.*?balance)',
    caseSensitive: false,
  );

  // ──── Merchant extraction patterns ────
  static final _merchantPatterns = [
    RegExp(
      "(?:at|to|@|for|VPA[:\\s])\\s*([A-Za-z0-9][\\w\\s.&'-]{1,40}?)(?:\\s*(?:on|ref|txn|UPI|via|\\.\|\$))",
      caseSensitive: false,
    ),
    RegExp(
      "(?:trf\\s+to|paid\\s+to|sent\\s+to)\\s+([A-Za-z][\\w\\s.&'-]{1,40}?)(?:\\s*(?:on|ref|txn|UPI|via|\\.\|\$))",
      caseSensitive: false,
    ),
  ];

  // ──── Known bank sender addresses ────
  static final _bankSenders = RegExp(
    r'(?:SBI|HDFC|ICICI|AXIS|KOTAK|PNB|BOB|CANARA|IDBI|YES|UNION|INDIAN|FEDERAL|INDUS|PAYTM|GPAY|PHONEPE|BHIM|UPI|BANK|NEFT|IMPS|RTGS)',
    caseSensitive: false,
  );

  // ──── Regular phone number pattern (to reject forwarded messages) ────
  static final _phoneNumberPattern = RegExp(
    r'^(?:\+?\d{1,4}[\s-]?)?\d{10,}$',
  );

  // ──── TRAI promotional sender prefixes (spam/ads) ────
  // In India, TRAI mandates sender ID format: XX-XXXXXX
  // TD- and BZ- are promotional, while VM-, JD-, AX-, BX-, DM- are
  // transactional. We reject known promotional prefixes.
  static final _promoSenderPrefix = RegExp(
    r'^(?:TD|BZ)-',
    caseSensitive: false,
  );

  // ──── Masked account number (strongest signal of a real transaction) ────
  // Real bank debit SMS always references the user's account like:
  //   "XX1234", "x1234", "a/c *5678", "A/C ending 1234", "Acct *9012"
  // Spam/loan-offer messages mention amounts but never have this.
  static final _maskedAccountPattern = RegExp(
    r'(?:a/?c\s*(?:\*|ending|no\.?|x+)\s*\d{3,6}|[xX]{1,4}\d{3,6}|acct?\s*\*?\s*\d{3,6}|\*{1,4}\d{3,6})',
    caseSensitive: false,
  );

  /// Parse a single SMS. Returns null if not a valid debit transaction.
  static ParsedTransaction? parse({
    required String body,
    required String sender,
    required DateTime date,
  }) {
    // Layer 1: Reject messages from regular phone numbers (forwarded SMS).
    final cleanSender = sender.replaceAll(RegExp(r'[\s\-()]'), '');
    if (_phoneNumberPattern.hasMatch(cleanSender)) {
      return null;
    }

    // Layer 2: Reject promotional/spam sender prefixes (TD-, BZ-).
    if (_promoSenderPrefix.hasMatch(sender)) {
      return null;
    }

    // Layer 3: Sender must contain a known bank/UPI identifier.
    if (!_bankSenders.hasMatch(sender)) {
      return null;
    }

    // Skip OTPs and promotional messages
    if (_skipPatterns.hasMatch(body)) return null;

    // Skip credit/refund messages — but only if there are no debit keywords
    if (_creditKeywords.hasMatch(body) && !_debitKeywords.hasMatch(body)) {
      return null;
    }

    // Extract amount
    double? amount;
    for (final pattern in _amountPatterns) {
      final match = pattern.firstMatch(body);
      if (match != null) {
        final raw = match.group(1)!.replaceAll(',', '');
        amount = double.tryParse(raw);
        if (amount != null && amount > 0) break;
      }
    }

    if (amount == null || amount <= 0) return null;

    // Layer 4: Body must contain a masked account/card number.
    // Real bank SMS: "debited from a/c XX1234" or "Card ending 5678"
    // Spam SMS: "Get loan up to Rs.5,00,000" — no account reference.
    if (!_maskedAccountPattern.hasMatch(body)) {
      return null;
    }

    // Extract merchant
    String merchant = _extractMerchant(body);

    return ParsedTransaction(
      amount: amount,
      merchant: merchant,
      date: date,
      rawBody: body,
      senderAddress: sender,
    );
  }

  static String _extractMerchant(String body) {
    for (final pattern in _merchantPatterns) {
      final match = pattern.firstMatch(body);
      if (match != null) {
        String merchant = match.group(1)!.trim();
        // Clean up extra whitespace
        merchant = merchant.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
        if (merchant.isNotEmpty && merchant.length > 1) {
          return _titleCase(merchant);
        }
      }
    }
    return 'Unknown';
  }

  static String _titleCase(String text) {
    if (text.isEmpty) return text;
    return text.split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  /// Filter a list of raw SMS data into parsed transactions.
  static List<ParsedTransaction> parseAll(List<Map<String, dynamic>> messages) {
    final transactions = <ParsedTransaction>[];
    for (final msg in messages) {
      final parsed = parse(
        body: msg['body'] as String? ?? '',
        sender: msg['sender'] as String? ?? '',
        date: msg['date'] as DateTime? ?? DateTime.now(),
      );
      if (parsed != null) {
        transactions.add(parsed);
      }
    }
    // Sort by date descending
    transactions.sort((a, b) => b.date.compareTo(a.date));
    return transactions;
  }
}
