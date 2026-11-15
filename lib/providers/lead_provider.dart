import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/lead_service.dart';
import 'auth_providers.dart';

final leadServiceProvider = Provider<LeadService>((ref) => LeadService());

final leadsStreamProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  final profileAsync = ref.watch(profileProvider);
  final userId = ref.watch(currentUserIdProvider);

  if (userId == null) {
    return Stream.value([]);
  }

  // Agar profile abhi load ho rahi hai, toh khali list bhej dein, stream ko block na karein
  if (profileAsync.isLoading) {
    return Stream.value([]);
  }

  final profile = profileAsync.value;
  if (profile == null) {
    return Stream.value([]);
  }

  final roleString = profile.role.name.toLowerCase();

  return ref.watch(leadServiceProvider).getLeadsStream(
    role: roleString,
    userId: userId,
  );
});