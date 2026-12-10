import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final agentProfileProvider =
FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final db = Supabase.instance.client;
  final uid = db.auth.currentUser!.id;

  // Profile data fetch kar rahe hain
  final profile = await db.from('profiles').select().eq('id', uid).single();
  return Map<String, dynamic>.from(profile);
});
