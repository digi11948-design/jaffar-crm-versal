import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';

class AuthRepository {
  AuthRepository(this._client);
  final SupabaseClient _client;

  Session? get currentSession => _client.auth.currentSession;
  Stream<AuthState> get authChanges => _client.auth.onAuthStateChange;

  Future<void> signIn(String email, String password) async {
    await _client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<void> sendPasswordReset(String email) =>
      _client.auth.resetPasswordForEmail(email.trim());

  /// Reads the signed-in user's own profile. Throws on any problem so the
  /// UI can show the real reason instead of guessing a role.
  Future<Profile> fetchMyProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) throw StateError('Not signed in.');
    final row = await _client
        .from('profiles')
        .select('id,email,full_name,phone,role,status,department_id,branch_id,theme')
        .eq('id', user.id)
        .maybeSingle();
    if (row == null) {
      throw StateError('No profile found for this account. Ask Admin.');
    }
    return Profile.fromMap(row);
  }
}
