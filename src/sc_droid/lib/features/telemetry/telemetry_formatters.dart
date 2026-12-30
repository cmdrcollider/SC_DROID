double normalizedValue(double value, double maximum) {
  if (maximum <= 0) return 0;
  return (value / maximum).clamp(0.0, 1.0);
}

String telemetryEnumName(Object value) {
  final text = value.toString();
  return text.contains('.') ? text.split('.').last : text;
}

String formatCredits(String value) {
  final negative = value.startsWith('-');
  final digits = negative ? value.substring(1) : value;
  if (digits.length <= 3) return value;
  final buffer = StringBuffer(negative ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}
