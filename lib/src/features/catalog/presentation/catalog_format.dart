const _symbols = {'USD': r'$', 'EUR': '€', 'GBP': '£', 'TRY': '₺', 'JPY': '¥'};

const _months = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String formatGrouped(String digits) {
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}

String formatMoney(double amount, String currency) {
  final decimals = currency == 'JPY' ? 0 : 2;
  final fixed = amount.abs().toStringAsFixed(decimals);
  final parts = fixed.split('.');
  final grouped = formatGrouped(parts.first);
  final number = parts.length > 1 ? '$grouped.${parts[1]}' : grouped;
  final symbol = _symbols[currency] ?? '$currency ';
  return '${amount < 0 ? '-' : ''}$symbol$number';
}

String formatNumber(int value) => formatGrouped(value.toString());

String formatDate(DateTime date) =>
    '${_months[date.month - 1].substring(0, 3)} ${date.day}, ${date.year}';

String formatMonthYear(DateTime date) =>
    '${_months[date.month - 1]} ${date.year}';

String dateKey(DateTime date) =>
    '${date.year}-${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
