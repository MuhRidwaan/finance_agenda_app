import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/notification_service.dart';
import '../data/agenda_model.dart';
import '../data/agenda_repository.dart';

class AgendaState {
  const AgendaState({
    this.agendas = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  final List<Agenda> agendas;
  final bool isLoading;
  final String? errorMessage;

  AgendaState copyWith({
    List<Agenda>? agendas,
    bool? isLoading,
    String? errorMessage,
  }) {
    return AgendaState(
      agendas: agendas ?? this.agendas,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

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
      agendas.sort((a, b) => b.startDate.compareTo(a.startDate));
      state = state.copyWith(agendas: agendas, isLoading: false);

      // Jadwalkan otomatis pengingat H-1, 2 jam, 1 jam untuk semua agenda mendatang
      for (final a in agendas) {
        localNotificationService.scheduleAgendaReminders(a);
      }
    } catch (_) {
      state = state.copyWith(
          isLoading: false, errorMessage: 'Gagal memuat agenda.');
    }
  }

  Future<bool> createAgenda({
    required String title,
    required String description,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final agenda = await repository.createAgenda(
          title: title,
          description: description,
          startDate: startDate,
          endDate: endDate);
      final updated = [agenda, ...state.agendas]
        ..sort((a, b) => b.startDate.compareTo(a.startDate));
      state = state.copyWith(agendas: updated);

      // Jadwalkan pengingat otomatis untuk agenda baru ini
      localNotificationService.scheduleAgendaReminders(agenda);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> updateAgenda({
    required String id,
    required String title,
    required String description,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      final updated = await repository.updateAgenda(
          id: id,
          title: title,
          description: description,
          startDate: startDate,
          endDate: endDate);
      final list = state.agendas.map((a) => a.id == id ? updated : a).toList()
        ..sort((a, b) => b.startDate.compareTo(a.startDate));
      state = state.copyWith(agendas: list);

      // Perbarui jadwal pengingat untuk agenda ini
      localNotificationService.scheduleAgendaReminders(updated);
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
      final list = state.agendas.map((a) => a.id == id ? updated : a).toList();
      state = state.copyWith(agendas: list);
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

      // Batalkan semua pengingat terdaftar untuk agenda ini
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
