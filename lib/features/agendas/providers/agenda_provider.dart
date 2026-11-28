import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/notification_service.dart';
import '../data/agenda_model.dart';
import '../data/agenda_repository.dart';

// ---------------------------------------------------------------------------
// Filter enum
// ---------------------------------------------------------------------------

enum AgendaFilter {
  all, // Semua
  upcoming, // Akan Datang
  ongoing, // Berlangsung
  completed, // Terlaksana
  cancelled, // Tidak Terlaksana
  unscheduled, // Rencana (tanpa jadwal)
}

extension AgendaFilterLabel on AgendaFilter {
  String get label {
    switch (this) {
      case AgendaFilter.all:
        return 'Semua';
      case AgendaFilter.upcoming:
        return 'Akan Datang';
      case AgendaFilter.ongoing:
        return 'Berlangsung';
      case AgendaFilter.completed:
        return 'Terlaksana';
      case AgendaFilter.cancelled:
        return 'Dibatalkan';
      case AgendaFilter.unscheduled:
        return 'Rencana';
    }
  }
}

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

class AgendaState {
  const AgendaState({
    this.agendas = const [],
    this.isLoading = false,
    this.errorMessage,
    this.activeFilter = AgendaFilter.all,
  });

  final List<Agenda> agendas;
  final bool isLoading;
  final String? errorMessage;
  final AgendaFilter activeFilter;

  AgendaState copyWith({
    List<Agenda>? agendas,
    bool? isLoading,
    String? errorMessage,
    AgendaFilter? activeFilter,
  }) {
    return AgendaState(
      agendas: agendas ?? this.agendas,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      activeFilter: activeFilter ?? this.activeFilter,
    );
  }

  /// Agenda yang sudah difilter & diurutkan sesuai [activeFilter].
  List<Agenda> get filtered {
    final now = DateTime.now();

    Iterable<Agenda> result = agendas;

    switch (activeFilter) {
      case AgendaFilter.upcoming:
        result = agendas.where((a) =>
            !a.isCompleted &&
            !a.isCancelled &&
            a.startDate != null &&
            a.startDate!.isAfter(now));
      case AgendaFilter.ongoing:
        result = agendas.where((a) =>
            !a.isCompleted &&
            !a.isCancelled &&
            a.startDate != null &&
            a.endDate != null &&
            a.startDate!.isBefore(now) &&
            a.endDate!.isAfter(now));
      case AgendaFilter.completed:
        result = agendas.where((a) => a.isCompleted);
      case AgendaFilter.cancelled:
        result = agendas.where((a) => a.isCancelled);
      case AgendaFilter.unscheduled:
        result = agendas
            .where((a) => a.isUnscheduled && !a.isCompleted && !a.isCancelled);
      case AgendaFilter.all:
        result = agendas;
    }

    final list = result.toList();

    // Sorting:
    // 1. Agenda berlangsung dulu (paling relevan)
    // 2. Agenda akan datang (terdekat dulu)
    // 3. Rencana tanpa jadwal
    // 4. Selesai / dibatalkan (terbaru dulu berdasarkan startDate)
    list.sort((a, b) {
      int priority(Agenda ag) {
        if (!ag.isCompleted &&
            !ag.isCancelled &&
            ag.startDate != null &&
            ag.endDate != null &&
            ag.startDate!.isBefore(now) &&
            ag.endDate!.isAfter(now)) return 0; // ongoing
        if (!ag.isCompleted &&
            !ag.isCancelled &&
            ag.startDate != null &&
            ag.startDate!.isAfter(now)) return 1; // upcoming
        if (ag.isUnscheduled && !ag.isCompleted && !ag.isCancelled) {
          return 2; // rencana
        }
        return 3; // selesai / dibatalkan
      }

      final pa = priority(a);
      final pb = priority(b);
      if (pa != pb) return pa.compareTo(pb);

      // Dalam grup yang sama, urutkan berdasarkan startDate
      final sa = a.startDate;
      final sb = b.startDate;
      if (sa == null && sb == null) return 0;
      if (sa == null) return 1;
      if (sb == null) return -1;
      // Upcoming: terdekat duluan; completed: terbaru duluan
      return pa == 3 ? sb.compareTo(sa) : sa.compareTo(sb);
    });

    return list;
  }
}

// ---------------------------------------------------------------------------
// Notifier
// ---------------------------------------------------------------------------

class AgendaNotifier extends StateNotifier<AgendaState> {
  AgendaNotifier({
    required this.repository,
    required this.localNotificationService,
  }) : super(const AgendaState()) {
    fetchAgendas();
  }

  final AgendaRepository repository;
  final LocalNotificationService localNotificationService;

  Future<void> fetchAgendas() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final agendas = await repository.fetchAgendas();
      state = state.copyWith(agendas: agendas, isLoading: false);

      // Jadwalkan pengingat untuk agenda yang memiliki tanggal
      for (final a in agendas) {
        if (!a.isUnscheduled) {
          localNotificationService.scheduleAgendaReminders(a);
        }
      }
    } catch (_) {
      state = state.copyWith(
          isLoading: false, errorMessage: 'Gagal memuat agenda.');
    }
  }

  void setFilter(AgendaFilter filter) {
    state = state.copyWith(activeFilter: filter);
  }

  Future<bool> createAgenda({
    required String title,
    required String description,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final agenda = await repository.createAgenda(
        title: title,
        description: description,
        startDate: startDate,
        endDate: endDate,
      );
      state = state.copyWith(agendas: [agenda, ...state.agendas]);
      if (!agenda.isUnscheduled) {
        localNotificationService.scheduleAgendaReminders(agenda);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> updateAgenda({
    required String id,
    required String title,
    required String description,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    try {
      final updated = await repository.updateAgenda(
        id: id,
        title: title,
        description: description,
        startDate: startDate,
        endDate: endDate,
      );
      state = state.copyWith(
        agendas: state.agendas.map((a) => a.id == id ? updated : a).toList(),
      );
      if (!updated.isUnscheduled) {
        localNotificationService.scheduleAgendaReminders(updated);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> updateStatus({
    required String id,
    required String status,
  }) async {
    try {
      final updated = await repository.updateStatus(id: id, status: status);
      state = state.copyWith(
        agendas: state.agendas.map((a) => a.id == id ? updated : a).toList(),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteAgenda(String id) async {
    try {
      await repository.deleteAgenda(id);
      state = state.copyWith(
          agendas: state.agendas.where((a) => a.id != id).toList());
      localNotificationService.cancelAgendaReminders(id);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> addMember({
    required String agendaId,
    required String email,
  }) async {
    try {
      await repository.addMember(agendaId: agendaId, email: email);
      return true;
    } catch (_) {
      return false;
    }
  }
}

final agendaNotifierProvider =
    StateNotifierProvider<AgendaNotifier, AgendaState>((ref) {
  return AgendaNotifier(
    repository: ref.watch(agendaRepositoryProvider),
    localNotificationService: ref.watch(localNotificationServiceProvider),
  );
});
