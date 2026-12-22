String money(num n) {
  final d = n.toDouble();
  final whole = d == d.roundToDouble();
  final s = d.toStringAsFixed(whole ? 0 : 2);
  // فواصل الآلاف
  final parts = s.split('.');
  final digits = parts[0].replaceAll('-', '');
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
    buf.write(digits[i]);
  }
  final sign = d < 0 ? '-' : '';
  return '$sign${buf.toString()}${parts.length > 1 ? '.${parts[1]}' : ''} ج.م';
}

/// حالة الطلب / التذكرة بالعربي
String statusAr(String s) {
  const map = {
    'pending': 'بانتظار الدفع',
    'paid': 'مدفوع',
    'failed': 'فاشل',
    'refunded': 'مسترد',
    'valid': 'صالح',
    'used': 'استُخدم',
  };
  return map[s] ?? s;
}
