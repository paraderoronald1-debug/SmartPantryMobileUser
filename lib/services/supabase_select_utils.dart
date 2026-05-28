String normalizeSelect(String select) {
  // Split by top-level commas (ignore commas inside parentheses)
  final tokens = <String>[];
  var buffer = StringBuffer();
  var depth = 0;
  for (var i = 0; i < select.length; i++) {
    final ch = select[i];
    if (ch == '(') {
      depth++;
      buffer.write(ch);
    } else if (ch == ')') {
      depth = (depth - 1).clamp(0, 9999);
      buffer.write(ch);
    } else if (ch == ',' && depth == 0) {
      tokens.add(buffer.toString().trim());
      buffer = StringBuffer();
    } else {
      buffer.write(ch);
    }
  }
  if (buffer.isNotEmpty) tokens.add(buffer.toString().trim());

  final Map<String, Set<String>> tableCols = {};
  final List<String> otherTokens = [];

  final dotted = RegExp(r'^([a-zA-Z0-9_]+)\.([a-zA-Z0-9_]+)$');
  final paren = RegExp(r'^([a-zA-Z0-9_]+)\((.*)\)$');

  for (final t in tokens) {
    if (t.isEmpty) continue;
    final mParen = paren.firstMatch(t);
    if (mParen != null) {
      // already nested, keep as-is
      otherTokens.add(t);
      continue;
    }

    final m = dotted.firstMatch(t);
    if (m != null) {
      final table = m[1]!;
      final col = m[2]!;
      tableCols.putIfAbsent(table, () => <String>{}).add(col);
    } else {
      otherTokens.add(t);
    }
  }

  final parts = <String>[];
  for (final entry in tableCols.entries) {
    final cols = entry.value.join(',');
    parts.add('${entry.key}($cols)');
  }
  parts.addAll(otherTokens);
  return parts.join(',');
}
