import 'package:flutter_test/flutter_test.dart';

import 'package:smart_pantry/services/supabase_response_utils.dart';

void main() {
  test('readNestedField reads top-level', () {
    final map = {
      'household_name': 'Home',
    };

    expect(
      readNestedField(
        map,
        'household_name',
        'householdName',
      ),
      'Home',
    );
  });

  test('readNestedField reads nested map', () {
    final map = {
      'households': {
        'household_name': 'Nested Home',
      },
    };

    expect(
      readNestedField(
        map,
        'household_name',
        'householdName',
      ),
      'Nested Home',
    );
  });

  test('readNestedField reads from list of maps', () {
    final map = {
      'households': [
        {
          'household_name': 'List Home',
        },
      ],
    };

    expect(
      readNestedField(
        map,
        'household_name',
        'householdName',
      ),
      'List Home',
    );
  });
}
