// lib/utils/auto_categorizer.dart
// Keyword-based automatic expense category suggestion

class AutoCategorizer {
  /// Returns a suggested category ID based on the expense notes/description.
  /// Falls back to 'other' if no match is found.
  static String suggestCategory(String text) {
    final lower = text.toLowerCase().trim();

    // Food & Dining
    if (_matches(lower, [
      'restaurant', 'food', 'lunch', 'dinner', 'breakfast', 'cafe', 'coffee',
      'pizza', 'burger', 'sushi', 'meal', 'eat', 'snack', 'swiggy', 'zomato',
      'hotel', 'biryani', 'dosa', 'tea', 'juice', 'bakery',
    ])) return 'food';

    // Travel
    if (_matches(lower, [
      'uber', 'ola', 'taxi', 'cab', 'auto', 'bus', 'train', 'metro', 'flight',
      'travel', 'ticket', 'petrol', 'fuel', 'gas', 'parking', 'toll', 'rapido',
      'irctc', 'indigo', 'airline', 'airport',
    ])) return 'travel';

    // Bills & Utilities
    if (_matches(lower, [
      'bill', 'electricity', 'water', 'gas bill', 'rent', 'broadband',
      'internet', 'wifi', 'jio', 'airtel', 'bsnl', 'dth', 'recharge',
      'maintenance', 'society', 'utility',
    ])) return 'bills';

    // Shopping
    if (_matches(lower, [
      'amazon', 'flipkart', 'myntra', 'ajio', 'nykaa', 'meesho', 'shopping',
      'clothes', 'shoes', 'shirt', 'dress', 'accessories', 'bag', 'watch',
      'mall', 'store', 'purchase',
    ])) return 'shopping';

    // Health
    if (_matches(lower, [
      'medicine', 'doctor', 'hospital', 'pharmacy', 'medical', 'health',
      'gym', 'clinic', 'dentist', 'apollo', 'netmeds', '1mg', 'chemist',
      'yoga', 'fitness', 'lab test',
    ])) return 'health';

    // Entertainment
    if (_matches(lower, [
      'movie', 'cinema', 'pvr', 'inox', 'netflix', 'amazon prime', 'hotstar',
      'spotify', 'youtube', 'gaming', 'game', 'concert', 'event', 'party',
      'club', 'show', 'theatre',
    ])) return 'entertainment';

    // Education
    if (_matches(lower, [
      'book', 'course', 'udemy', 'coursera', 'school', 'college', 'fees',
      'tuition', 'coaching', 'exam', 'stationery', 'pen', 'notebook',
      'education', 'class', 'learning',
    ])) return 'education';

    // Subscriptions
    if (_matches(lower, [
      'subscription', 'plan', 'membership', 'annual', 'monthly plan',
      'icloud', 'google one', 'dropbox', 'canva', 'slack',
    ])) return 'subscriptions';

    // Groceries
    if (_matches(lower, [
      'grocery', 'groceries', 'vegetables', 'fruits', 'milk', 'bread',
      'rice', 'dal', 'flour', 'supermarket', 'bigbasket', 'blinkit',
      'zepto', 'dmart', 'reliance fresh', 'nature basket',
    ])) return 'groceries';

    return 'other';
  }

  static bool _matches(String text, List<String> keywords) {
    return keywords.any((k) => text.contains(k));
  }
}
