class TrialCsvReader {
  static List<List<String>> parse(String input) {
    final rows = <List<String>>[];
    var row = <String>[];
    final field = StringBuffer();
    var quoted = false;

    for (var index = 0; index < input.length; index++) {
      final char = input[index];
      if (quoted) {
        if (char == '"') {
          if (index + 1 < input.length && input[index + 1] == '"') {
            field.write('"');
            index++;
          } else {
            quoted = false;
          }
        } else {
          field.write(char);
        }
        continue;
      }

      if (char == '"' && field.isEmpty) {
        quoted = true;
      } else if (char == ',') {
        row.add(field.toString());
        field.clear();
      } else if (char == '\n' || char == '\r') {
        if (char == '\r' &&
            index + 1 < input.length &&
            input[index + 1] == '\n') {
          index++;
        }
        row.add(field.toString());
        field.clear();
        if (row.any((value) => value.isNotEmpty)) rows.add(row);
        row = <String>[];
      } else {
        field.write(char);
      }
    }

    if (quoted) throw const FormatException('Unterminated quoted CSV field.');
    if (field.isNotEmpty || row.isNotEmpty) {
      row.add(field.toString());
      if (row.any((value) => value.isNotEmpty)) rows.add(row);
    }
    return rows;
  }

  static List<Map<String, String>> parseRecords(String input) {
    final rows = parse(input);
    if (rows.isEmpty) return const [];
    final header = rows.first;
    if (header.isEmpty || header.any((value) => value.trim().isEmpty)) {
      throw const FormatException('CSV header contains an empty column.');
    }
    return rows.skip(1).map((row) {
      return <String, String>{
        for (var index = 0; index < header.length; index++)
          header[index]: index < row.length ? row[index] : '',
      };
    }).toList(growable: false);
  }
}
