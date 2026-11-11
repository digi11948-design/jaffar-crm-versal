import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';
import '../repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
      (ref) => AuthRepository(Supabase.instance.client),
);

/// Emits whenever the user signs in, signs out or the token refreshes.
final authStateProvider = StreamProvider<AuthState>(
      (ref) => ref.watch(authRepositoryProvider).authChanges,
);

/// The signed-in user's id, or null. Token refreshes do not change this,
/// so the profile is not re-fetched on every refresh.
final currentUserIdProvider = Provider<String?>((ref) {
  ref.watch(authStateProvider);
  return Supabase.instance.client.auth.currentUser?.id;
});

/// Loads the profile for the current user. Re-runs when the user changes.
final profileProvider = FutureProvider<Profile?>((ref) async {
  final uid = ref.watch(currentUserIdProvider);
  if (uid == null) return null;
  return ref.watch(authRepositoryProvider).fetchMyProfile();
});