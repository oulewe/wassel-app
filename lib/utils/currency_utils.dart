class CurrencyUtils {
  static const String symbol = 'MRU';
  static const String code = 'MRU';
  static const String name = 'أوقية موريتانية';
  
  // تنسيق المبلغ
  static String format(double amount) {
    return '${amount.toStringAsFixed(2)} $symbol';
  }
  
  // تنسيق المبلغ بدون كسور
  static String formatCompact(double amount) {
    return '${amount.toStringAsFixed(0)} $symbol';
  }
}