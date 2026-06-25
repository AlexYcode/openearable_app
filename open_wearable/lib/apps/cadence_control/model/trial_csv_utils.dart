import 'dart:convert';

abstract final class TrialCsvUtils {
  static String escapeCsvValue(Object? value) {
    if (value == null) {
      return '';
    }

    final String raw = switch (value) {
      DateTime dateTime => dateTime.toUtc().toIso8601String(),
      bool flag => flag ? 'true' : 'false',
      num number => number.toString(),
      Map<String, dynamic> map => jsonEncode(map),
      List<dynamic> list => jsonEncode(list),
      _ => value.toString(),
    };

    final bool mustQuote = raw.contains(',') ||
        raw.contains('"') ||
        raw.contains('\n') ||
        raw.contains('\r');

    if (!mustQuote) {
      return raw;
    }

    final escaped = raw.replaceAll('"', '""');
    return '"$escaped"';
  }

  static String encodeCsvRow(List<Object?> values) {
    return values.map(escapeCsvValue).join(',');
  }
}
