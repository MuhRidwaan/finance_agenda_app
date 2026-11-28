import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/wedding_models.dart';
import '../data/wedding_repository.dart';

class WeddingStateNotifier extends AsyncNotifier<WeddingOverview?> {
  @override
  Future<WeddingOverview?> build() async {
    return _fetch();
  }

  Future<WeddingOverview?> _fetch() async {
    final repo = ref.read(weddingRepositoryProvider);
    return await repo.fetchWedding();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() => _fetch());
  }

  Future<void> createWedding({
    required String title,
    required String brideName,
    required String groomName,
    required DateTime weddingDate,
    String? venueName,
    double totalBudget = 0.0,
    String? notes,
    bool seedTemplate = true,
  }) async {
    try {
      final repo = ref.read(weddingRepositoryProvider);
      state = const AsyncValue.loading();
      await repo.createWedding(
        title: title,
        brideName: brideName,
        groomName: groomName,
        weddingDate: weddingDate,
        venueName: venueName,
        totalBudget: totalBudget,
        notes: notes,
        seedTemplate: seedTemplate,
      );
      await refresh();
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> deleteWedding(String id) async {
    try {
      final repo = ref.read(weddingRepositoryProvider);
      state = const AsyncValue.loading();
      await repo.deleteWedding(id);
      await refresh();
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> updateWedding(Map<String, dynamic> data) async {
    try {
      final repo = ref.read(weddingRepositoryProvider);
      await repo.updateWedding(data);
      await refresh();
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  // ── Checklist Actions ──────────────────────────────────────────────────
  Future<void> toggleChecklistStatus(WeddingChecklist item) async {
    try {
      final repo = ref.read(weddingRepositoryProvider);
      final newStatus = item.status == 'completed' ? 'pending' : 'completed';
      await repo.updateChecklist(item.id, {'status': newStatus});
      await refresh();
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> addChecklist(Map<String, dynamic> data) async {
    try {
      final repo = ref.read(weddingRepositoryProvider);
      await repo.addChecklist(data);
      await refresh();
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> updateChecklist(String id, Map<String, dynamic> data) async {
    try {
      final repo = ref.read(weddingRepositoryProvider);
      await repo.updateChecklist(id, data);
      await refresh();
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> deleteChecklist(String id) async {
    try {
      final repo = ref.read(weddingRepositoryProvider);
      await repo.deleteChecklist(id);
      await refresh();
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  // ── Budget Actions ─────────────────────────────────────────────────────
  Future<void> addBudget(Map<String, dynamic> data) async {
    try {
      final repo = ref.read(weddingRepositoryProvider);
      await repo.addBudget(data);
      await refresh();
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> updateBudget(String id, Map<String, dynamic> data) async {
    try {
      final repo = ref.read(weddingRepositoryProvider);
      await repo.updateBudget(id, data);
      await refresh();
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> deleteBudget(String id) async {
    try {
      final repo = ref.read(weddingRepositoryProvider);
      await repo.deleteBudget(id);
      await refresh();
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  // ── Guest Actions ──────────────────────────────────────────────────────
  Future<void> addGuest(Map<String, dynamic> data) async {
    try {
      final repo = ref.read(weddingRepositoryProvider);
      await repo.addGuest(data);
      await refresh();
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> updateGuest(String id, Map<String, dynamic> data) async {
    try {
      final repo = ref.read(weddingRepositoryProvider);
      await repo.updateGuest(id, data);
      await refresh();
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> updateGuestRsvp(String id, String rsvpStatus) async {
    try {
      final repo = ref.read(weddingRepositoryProvider);
      await repo.updateGuest(id, {'rsvp_status': rsvpStatus});
      await refresh();
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> deleteGuest(String id) async {
    try {
      final repo = ref.read(weddingRepositoryProvider);
      await repo.deleteGuest(id);
      await refresh();
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  // ── Vendor Actions ─────────────────────────────────────────────────────
  Future<void> addVendor(Map<String, dynamic> data) async {
    try {
      final repo = ref.read(weddingRepositoryProvider);
      await repo.addVendor(data);
      await refresh();
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> updateVendor(String id, Map<String, dynamic> data) async {
    try {
      final repo = ref.read(weddingRepositoryProvider);
      await repo.updateVendor(id, data);
      await refresh();
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> deleteVendor(String id) async {
    try {
      final repo = ref.read(weddingRepositoryProvider);
      await repo.deleteVendor(id);
      await refresh();
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  // ── Timeline Actions ───────────────────────────────────────────────────
  Future<void> addTimeline(Map<String, dynamic> data) async {
    try {
      final repo = ref.read(weddingRepositoryProvider);
      await repo.addTimeline(data);
      await refresh();
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> updateTimeline(String id, Map<String, dynamic> data) async {
    try {
      final repo = ref.read(weddingRepositoryProvider);
      await repo.updateTimeline(id, data);
      await refresh();
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> deleteTimeline(String id) async {
    try {
      final repo = ref.read(weddingRepositoryProvider);
      await repo.deleteTimeline(id);
      await refresh();
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  // ── Member Actions ─────────────────────────────────────────────────────
  Future<bool> inviteMember(String weddingId, String email) async {
    try {
      final repo = ref.read(weddingRepositoryProvider);
      await repo.inviteMember(weddingId, email);
      await refresh();
      return true;
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
      return false;
    }
  }

  Future<bool> removeMember(String weddingId, String userId) async {
    try {
      final repo = ref.read(weddingRepositoryProvider);
      await repo.removeMember(weddingId, userId);
      await refresh();
      return true;
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
      return false;
    }
  }
}

final weddingNotifierProvider =
    AsyncNotifierProvider<WeddingStateNotifier, WeddingOverview?>(
  WeddingStateNotifier.new,
);
