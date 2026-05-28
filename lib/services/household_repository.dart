import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/household.dart';
import '../models/household_member.dart';

class HouseholdRepository {
  HouseholdRepository(this._client);

  final SupabaseClient _client;

  static const _householdsTable = 'households';
  static const _membersTable = 'household_members';
  static const _invitesTable = 'household_invites';

  Future<Household?> fetchHouseholdForUser(String userId) async {
    if (userId.isEmpty) {
      return null;
    }

    final memberRows = await _client
        .from(_membersTable)
        .select()
        .eq('user_id', userId)
        .limit(1)
        .maybeSingle();

    if (memberRows == null) {
      return null;
    }

    final householdId = memberRows['household_id']?.toString();
    if (householdId == null || householdId.isEmpty) {
      return null;
    }

    final householdRow = await _client
        .from(_householdsTable)
        .select()
        .eq('id', householdId)
        .maybeSingle();
    if (householdRow is! Map<String, dynamic>) {
      return null;
    }

    return Household.fromMap(householdRow);
  }

  Future<Household?> fetchHouseholdByInviteCode(String inviteCode) async {
    final trimmedCode = inviteCode.trim();
    if (trimmedCode.isEmpty) {
      return null;
    }

    final householdRow = await _client
        .from(_householdsTable)
        .select()
        .eq('invite_code', trimmedCode)
        .limit(1)
        .maybeSingle();

    if (householdRow is Map<String, dynamic>) {
      return Household.fromMap(householdRow);
    }

    final inviteRow = await _client
        .from(_invitesTable)
        .select()
        .eq('invite_code', trimmedCode)
        .limit(1)
        .maybeSingle();

    if (inviteRow is! Map<String, dynamic>) {
      return null;
    }

    final householdId = inviteRow['household_id']?.toString();
    if (householdId == null || householdId.isEmpty) {
      return null;
    }

    final householdById = await _client
        .from(_householdsTable)
        .select()
        .eq('id', householdId)
        .limit(1)
        .maybeSingle();

    if (householdById is! Map<String, dynamic>) {
      return null;
    }

    return Household.fromMap(householdById);
  }

  Future<Household> joinHouseholdByInviteCode({
    required String inviteCode,
    required String userId,
  }) async {
    final household = await fetchHouseholdByInviteCode(inviteCode);
    if (household == null) {
      throw Exception('Invalid invite code.');
    }

    final existingMembership = await _client
        .from(_membersTable)
        .select()
        .eq('user_id', userId)
        .eq('household_id', household.id)
        .maybeSingle();

    if (existingMembership != null) {
      throw Exception('You are already a member of this household.');
    }

    await _client.from(_membersTable).insert({
      'household_id': household.id,
      'user_id': userId,
      'role': 'member',
      'joined_at': DateTime.now().toIso8601String(),
    });

    return household;
  }

  Future<Household> createHousehold({
    required String householdName,
    required String adminId,
  }) async {
    final householdRow = await _client
        .from(_householdsTable)
        .insert({'household_name': householdName.trim(), 'admin_id': adminId})
        .select()
        .single();

    final household = Household.fromMap(householdRow);

    await _client.from(_membersTable).insert({
      'household_id': household.id,
      'user_id': adminId,
      'role': 'admin',
      'joined_at': DateTime.now().toIso8601String(),
    });

    return household;
  }

  Future<void> joinHousehold({
    required String householdId,
    required String userId,
    String role = 'member',
  }) async {
    await _client.from(_membersTable).insert({
      'household_id': householdId,
      'user_id': userId,
      'role': role,
      'joined_at': DateTime.now().toIso8601String(),
    });
  }

  Stream<List<HouseholdMember>> watchHouseholdMembers(String householdId) {
    if (householdId.isEmpty) {
      return Stream.value(const <HouseholdMember>[]);
    }

    return _client
        .from(_membersTable)
        .stream(primaryKey: ['id'])
        .eq('household_id', householdId)
        .order('joined_at', ascending: true)
        .map((rows) => _rowsToMembers(rows));
  }

  List<HouseholdMember> _rowsToMembers(List<dynamic> rows) {
    return rows
        .whereType<Map<String, dynamic>>()
        .map(HouseholdMember.fromMap)
        .toList(growable: false);
  }
}
