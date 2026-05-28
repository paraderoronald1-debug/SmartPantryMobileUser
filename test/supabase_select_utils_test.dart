import 'package:flutter_test/flutter_test.dart';

import 'package:smart_pantry/services/supabase_select_utils.dart';

void main() {
  test('normalize dotted selects into nested syntax', () {
    const input = 'households.household_name,users.id,price';

    final out = normalizeSelect(input);

    expect(
      out.contains('households(household_name)'),
      isTrue,
    );

    expect(
      out.contains('users(id)'),
      isTrue,
    );

    expect(
      out.contains('price'),
      isTrue,
    );
  });

  test('leaves nested selects intact', () {
    const input = 'households(household_name,admin_id),price';

    final out = normalizeSelect(input);

    expect(
      out.contains(
        'households(household_name,admin_id)',
      ),
      isTrue,
    );

    expect(
      out.contains('price'),
      isTrue,
    );
  });
}
