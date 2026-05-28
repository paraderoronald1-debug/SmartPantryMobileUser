dynamic readNestedField(
    Map<String, dynamic> map, String snakeCase, String camelCase,
    {int maxDepth = 3}) {
  dynamic readFrom(Map m, int depth) {
    if (depth < 0 || m.isEmpty) return null;
    if (m.containsKey(snakeCase)) return m[snakeCase];
    if (m.containsKey(camelCase)) return m[camelCase];

    for (final value in m.values) {
      if (value is Map<String, dynamic>) {
        final found = readFrom(value, depth - 1);
        if (found != null) return found;
      } else if (value is List) {
        for (final item in value) {
          if (item is Map<String, dynamic>) {
            final found = readFrom(item, depth - 1);
            if (found != null) return found;
          }
        }
      }
    }

    return null;
  }

  return readFrom(map, maxDepth);
}
