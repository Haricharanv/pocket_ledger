import 'dart:convert';
import 'package:http/http.dart' as http;

/// Two-tier expense categorization service.
///
/// Tier 1: Keyword-based matching (offline, instant).
/// Tier 2: Groq AI fallback (online, when keywords don't match).
class Categorizer {
  static const _groqEndpoint =
      'https://api.groq.com/openai/v1/chat/completions';

  /// Keyword → Category mapping for Indian merchants / services.
  static const Map<String, List<String>> _keywordMap = {
    'Food': [
      'swiggy', 'zomato', 'restaurant', 'cafe', 'bakery', 'pizza', 'biryani',
      'canteen', 'mess', 'food', 'dominos', 'mcdonalds', 'kfc', 'starbucks',
      'chai', 'burger', 'kitchen', 'dhaba', 'eat', 'dine', 'dosa', 'idli',
      'subway', 'dunkin', 'baskin', 'haldiram', 'barbeque', 'bbq', 'hotel',
      'maggi', 'snack', 'juice', 'tea', 'coffee', 'grocery', 'grofers',
      'bigbasket', 'blinkit', 'zepto', 'instamart', 'supermarket', 'dmart',
    ],
    'Transport': [
      'uber', 'ola', 'rapido', 'metro', 'fuel', 'petrol', 'diesel', 'parking',
      'toll', 'irctc', 'bus', 'auto', 'cab', 'taxi', 'ride', 'namma',
      'yulu', 'bounce', 'vogo', 'redbus', 'makemytrip', 'goibibo',
      'cleartrip', 'indigo', 'spicejet', 'airindia', 'train', 'flight',
      'airline', 'airport', 'fastag',
    ],
    'Shopping': [
      'amazon', 'flipkart', 'myntra', 'ajio', 'mart', 'mall', 'store',
      'shop', 'reliance', 'meesho', 'tatacliq', 'nykaa', 'croma', 'vijay',
      'decathlon', 'ikea', 'lifestyle', 'pantaloons', 'zara', 'hm',
      'westside', 'shoppers', 'retail', 'fashion', 'cloth', 'wear',
      'electronics', 'mobile', 'phone', 'laptop',
    ],
    'Bills': [
      'electricity', 'jio', 'airtel', 'vi', 'bsnl', 'wifi', 'broadband',
      'water', 'gas', 'recharge', 'bill', 'postpaid', 'prepaid', 'dth',
      'tatasky', 'dish', 'rent', 'emi', 'loan', 'insurance', 'premium',
      'maintenance', 'society', 'cylinder', 'lpg', 'piped',
    ],
    'Entertainment': [
      'netflix', 'spotify', 'hotstar', 'prime', 'movie', 'pvr', 'inox',
      'gaming', 'steam', 'playstation', 'xbox', 'youtube', 'disney',
      'jiocinema', 'sonyliv', 'zee5', 'concert', 'event', 'ticket',
      'bookmyshow', 'amusement', 'park', 'club',
    ],
    'Health': [
      'pharmacy', 'medical', 'hospital', 'doctor', 'apollo', 'medplus',
      'gym', 'fitness', '1mg', 'netmeds', 'pharmeasy', 'healthkart',
      'clinic', 'lab', 'diagnostic', 'test', 'scan', 'medicine', 'tablet',
      'vitamin', 'protein', 'wellness', 'yoga', 'cult',
    ],
    'Education': [
      'udemy', 'coursera', 'books', 'stationery', 'college', 'tuition',
      'course', 'school', 'university', 'exam', 'fee', 'library',
      'notebook', 'pen', 'study', 'unacademy', 'byjus', 'vedantu',
      'academic', 'semester', 'textbook', 'skillshare',
    ],
  };

  /// Categorize based on merchant name and SMS body using keyword matching.
  /// Returns null if no keyword match is found.
  static String? categorizeByKeyword(String merchant, String smsBody) {
    final searchText = '${merchant.toLowerCase()} ${smsBody.toLowerCase()}';

    // Score each category by counting keyword hits
    String? bestCategory;
    int bestScore = 0;

    for (final entry in _keywordMap.entries) {
      int score = 0;
      for (final keyword in entry.value) {
        if (searchText.contains(keyword)) {
          score++;
        }
      }
      if (score > bestScore) {
        bestScore = score;
        bestCategory = entry.key;
      }
    }

    return bestCategory;
  }

  /// Categorize using Groq AI (LLaMA). Returns a category name or 'Other'.
  static Future<String> categorizeByAI({
    required String merchant,
    required String smsBody,
    required String apiKey,
  }) async {
    if (apiKey.isEmpty) return 'Other';

    try {
      final response = await http.post(
        Uri.parse(_groqEndpoint),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': 'llama-3.3-70b-versatile',
          'messages': [
            {
              'role': 'system',
              'content':
                  'You are an expense categorizer. Given an SMS transaction message, classify it into EXACTLY ONE of these categories: Food, Transport, Shopping, Bills, Entertainment, Health, Education, Other. Reply with ONLY the category name, nothing else.',
            },
            {
              'role': 'user',
              'content':
                  'SMS: "$smsBody"\nMerchant: "$merchant"',
            },
          ],
          'temperature': 0,
          'max_tokens': 10,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final result =
            (data['choices']?[0]?['message']?['content'] as String?)?.trim() ??
                'Other';

        // Validate the response is one of our categories
        const validCategories = [
          'Food', 'Transport', 'Shopping', 'Bills',
          'Entertainment', 'Health', 'Education', 'Other',
        ];

        for (final cat in validCategories) {
          if (result.toLowerCase() == cat.toLowerCase()) {
            return cat;
          }
        }
      }

      return 'Other';
    } catch (e) {
      return 'Other';
    }
  }

  /// Full categorization pipeline: keyword first, then AI fallback.
  static Future<String> categorize({
    required String merchant,
    required String smsBody,
    String? apiKey,
  }) async {
    // Tier 1: Keyword match
    final keywordResult = categorizeByKeyword(merchant, smsBody);
    if (keywordResult != null) return keywordResult;

    // Tier 2: AI fallback
    if (apiKey != null && apiKey.isNotEmpty) {
      return categorizeByAI(
        merchant: merchant,
        smsBody: smsBody,
        apiKey: apiKey,
      );
    }

    return 'Other';
  }
}
