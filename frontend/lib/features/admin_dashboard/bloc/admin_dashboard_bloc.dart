import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'admin_dashboard_event.dart';
import 'admin_dashboard_state.dart';
import '../repositories/admin_dashboard_repository.dart';
import '../../../core/models/models.dart';
import '../../../core/models/team.dart';
import '../../../core/utils/hour_calculator.dart';
import '../../../core/utils/api_result.dart';

import '../../time_clock/domain/repositories/i_clock_repository.dart';
import '../../time_clock/domain/entities/clock_entry.dart';

class AdminDashboardBloc
    extends Bloc<AdminDashboardEvent, AdminDashboardState> {
  final AdminDashboardRepository _repository;
  final IClockRepository _clockRepository;

  // Contexte de filtrage
  String? _lastFilteredUserId;
  DateTime? _lastFilterStartDate;
  DateTime? _lastFilterEndDate;

  AdminDashboardBloc({
    required AdminDashboardRepository repository,
    required IClockRepository clockRepository,
  })  : _repository = repository,
        _clockRepository = clockRepository,
        super(const AdminDashboardInitial()) {
    // User events
    on<LoadAllUsers>(_onLoadAllUsers);
    on<UpdateUser>(_onUpdateUser);
    on<DeleteUser>(_onDeleteUser);
    on<ReactivateUser>(_onReactivateUser);
    on<FilterUsers>(_onFilterUsers);

    // Time Clock events
    on<LoadAllClockEntries>(_onLoadAllClockEntries);
    on<UpdateClockEntry>(_onUpdateClockEntry);
    on<DeleteClockEntry>(_onDeleteClockEntry);
    on<CreateClockEntry>(_onCreateClockEntry);
    on<FilterClockEntries>(_onFilterClockEntries);

    // Team events
    on<LoadAllTeams>(_onLoadAllTeams);
    on<UpdateTeam>(_onUpdateTeam);
    on<DeleteTeam>(_onDeleteTeam);
    on<LoadAdminHomeSummary>(_onLoadAdminHomeSummary);

    // --- LES EVENT CRITIQUES CORRIGÉS ---
    on<AddMemberToTeam>(_onAddMemberToTeam);
    on<RemoveMemberFromTeam>(_onRemoveMemberFromTeam);

    on<LoadTeamKpi>(_onLoadTeamKpi);
    on<LoadGlobalStats>(_onLoadGlobalStats);
  }

  /// Méthode robuste pour convertir n'importe quelle erreur en message clair
  /// Intercepte les JSON du backend pour les traduire en français
  String _safeString(dynamic failureOrMessage) {
    try {
      dynamic msg;
      
      // Si c'est un objet ApiFailure, on prend son message
      if (failureOrMessage is ApiFailure) {
        msg = failureOrMessage.message;
      } else {
        msg = failureOrMessage;
      }

      // Interception globale avant même de vérifier le type exact
      // Pour les erreurs de contrainte unique_together du backend
      final stringMsg = msg.toString();
      if (stringMsg.contains("The fields user, timestamp must make a unique set") || 
          stringMsg.contains("unique set")) {
        return "Un pointage existe déjà pour cet utilisateur à cette date et heure précises.";
      }

      // 1. Si c'est déjà du texte simple
      if (msg is String) {
        // Traduction rapide des messages anglais courants du backend si nécessaire
        if (msg.contains("Ce numéro de téléphone est déjà associé à un autre utilisateur.")) {
          return "Ce numéro de téléphone est déjà associé à un autre utilisateur.";
        }
        if (msg.contains("Un utilisateur avec cet email existe déjà.")) {
          return "Cette adresse email est déjà utilisée.";
        }
        return msg;
      }

      // 2. Si c'est un Map (JSON d'erreur type Django/DRF)
      if (msg is Map) {
        // Priorité aux erreurs spécifiques connues
        if (msg.containsKey('phone')) {
          return "Ce numéro de téléphone est déjà utilisé par un autre compte.";
        }
        if (msg.containsKey('email')) {
          return "Cet email est déjà utilisé par un autre compte.";
        }
        if (msg.containsKey('password')) {
          return "Le mot de passe ne respecte pas les critères de sécurité.";
        }
        if (msg.containsKey('non_field_errors')) {
          final errs = msg['non_field_errors'];
          
          // Vérification du contenu spécifique de la liste non_field_errors
          final errString = errs.toString();
          if (errString.contains("unique set")) {
            return "Un pointage existe déjà pour cet utilisateur à cette date et heure précises.";
          }
          
          if (errs is List) return errs.join('\n');
          return errs.toString();
        }

        // Sinon on concatène toutes les valeurs
        final buffer = StringBuffer();
        for (var value in msg.values) {
          if (value is List) {
            buffer.writeln(value.join('\n'));
          } else {
            buffer.writeln(value.toString());
          }
        }
        return buffer.toString().trim();
      }

      // 3. Si c'est une liste
      if (msg is List) {
        return msg.join('\n');
      }

      // 4. Fallback ultime
      return msg.toString();
    } catch (e) {
      return "Une erreur inattendue est survenue lors du traitement de la requête.";
    }
  }

  // ... (Méthodes Users) ...
  Future<void> _onLoadAllUsers(
      LoadAllUsers event, Emitter<AdminDashboardState> emit) async {
    emit(const AdminDashboardLoading());
    final result = await _repository.getAllUsers();
    if (result is ApiSuccess<List<User>>) {
      emit(UsersLoaded(users: result.data, filteredUsers: result.data));
    } else if (result is ApiFailure) {
      emit(AdminDashboardError(_safeString(result)));
    }
  }

  Future<void> _onUpdateUser(
      UpdateUser event, Emitter<AdminDashboardState> emit) async {
    emit(const AdminDashboardLoading());
    final result = await _repository.updateUser(
        userId: event.userId,
        email: event.email,
        firstName: event.firstName,
        lastName: event.lastName,
        phone: event.phone,
        role: event.role?.value,
        isActive: event.isActive,
        password: event.password);
    if (result is ApiSuccess<User>) {
      add(const LoadAllUsers());
      emit(UserUpdated(user: result.data, message: 'Utilisateur mis à jour'));
    } else if (result is ApiFailure) {
      // C'est ici que le crash se produisait. _safeString va le bloquer.
      emit(AdminDashboardError(_safeString(result)));
    }
  }

  Future<void> _onDeleteUser(
      DeleteUser event, Emitter<AdminDashboardState> emit) async {
    emit(const AdminDashboardLoading());
    final result = await _repository.deleteUser(event.userId);
    if (result is ApiSuccess) {
      add(const LoadAllUsers());
      emit(const UserDeleted('Utilisateur désactivé'));
    } else if (result is ApiFailure) {
      emit(AdminDashboardError(_safeString(result)));
      await Future.delayed(const Duration(milliseconds: 100));
      add(const LoadAllUsers());
    }
  }

  Future<void> _onReactivateUser(
      ReactivateUser event, Emitter<AdminDashboardState> emit) async {
    emit(const AdminDashboardLoading());
    final result = await _repository.reactivateUser(event.userId);
    if (result is ApiSuccess<User>) {
      add(const LoadAllUsers());
      emit(UserUpdated(user: result.data, message: 'Utilisateur réactivé'));
    } else if (result is ApiFailure) {
      emit(AdminDashboardError(_safeString(result)));
    }
  }

  Future<void> _onFilterUsers(
      FilterUsers event, Emitter<AdminDashboardState> emit) async {
    if (state is! UsersLoaded) return;
    final currentState = state as UsersLoaded;
    final query = event.query.toLowerCase();
    if (query.isEmpty) {
      emit(UsersLoaded(
          users: currentState.users, filteredUsers: currentState.users));
      return;
    }
    final filtered = currentState.users.where((user) {
      return user.fullName.toLowerCase().contains(query) ||
          user.email.toLowerCase().contains(query) ||
          (user.phone.toLowerCase().contains(query));
    }).toList();
    emit(UsersLoaded(users: currentState.users, filteredUsers: filtered));
  }

  // ... (Méthodes ClockEntries) ...
  Future<void> _onLoadAllClockEntries(
    LoadAllClockEntries event,
    Emitter<AdminDashboardState> emit,
  ) async {
    final isFirstPage = event.page == 1;
    if (isFirstPage) {
      emit(const AdminDashboardLoading());
    }

    _lastFilteredUserId = event.userId;
    _lastFilterStartDate = event.startDate;
    _lastFilterEndDate = event.endDate;

    if (event.userId == null) {
      emit(const AdminDashboardError("Veuillez sélectionner un utilisateur"));
      return;
    }

    final result = await _clockRepository.getHistory(
      userId: event.userId!,
      startDate: event.startDate,
      endDate: event.endDate,
      page: event.page,
      pageSize: event.pageSize,
      fetchAll: true,
    );

    if (result is ApiSuccess<List<ClockEntry>>) {
      final newEntries = result.data;

      List<ClockEntry> allEntries;
      if (state is ClockEntriesLoaded && !isFirstPage) {
        allEntries = (state as ClockEntriesLoaded).entries + newEntries;
      } else {
        allEntries = newEntries;
      }

      final rawStats = HourCalculator.calculateStats(allEntries);
      final formattedStats = HourCalculator.formatStats(rawStats);

      final duration =
          event.endDate?.difference(event.startDate ?? DateTime.now()).inDays ??
              0;
      final groupByMonth = duration > 31;

      final chartData = HourCalculator.calculateGroupedHours(
        allEntries,
        groupByMonth: groupByMonth,
      );

      final hasMore = newEntries.length >= event.pageSize;

      emit(ClockEntriesLoaded(
        entries: allEntries,
        filteredEntries: allEntries,
        formattedStats: formattedStats,
        chartData: chartData,
        currentPage: event.page,
        totalCount: 0,
        hasMore: hasMore,
      ));
    } else if (result is ApiFailure) {
      emit(AdminDashboardError(_safeString(result)));
    }
  }

  Future<void> _onUpdateClockEntry(
    UpdateClockEntry event,
    Emitter<AdminDashboardState> emit,
  ) async {
    emit(const AdminDashboardLoading());

    final result = await _clockRepository.updateEntry(
      entryId: event.clockId,
      timestamp: event.timestamp,
      note: event.note,
    );

    if (result is ApiSuccess<ClockEntry>) {
      add(LoadAllClockEntries(
        userId: _lastFilteredUserId,
        startDate: _lastFilterStartDate,
        endDate: _lastFilterEndDate,
      ));
      emit(ClockEntryUpdated(
          entry: result.data, message: 'Pointage mis à jour'));
    } else if (result is ApiFailure) {
      emit(AdminDashboardError(_safeString(result)));
    }
  }

  Future<void> _onDeleteClockEntry(
    DeleteClockEntry event,
    Emitter<AdminDashboardState> emit,
  ) async {
    emit(const AdminDashboardLoading());

    final result = await _clockRepository.deleteEntry(event.clockId);

    if (result is ApiSuccess) {
      add(LoadAllClockEntries(
        userId: _lastFilteredUserId,
        startDate: _lastFilterStartDate,
        endDate: _lastFilterEndDate,
      ));
      emit(const ClockEntryDeleted('Pointage supprimé'));
    } else if (result is ApiFailure) {
      emit(AdminDashboardError(_safeString(result)));
      await Future.delayed(const Duration(milliseconds: 100));
      add(LoadAllClockEntries(
        userId: _lastFilteredUserId,
        startDate: _lastFilterStartDate,
        endDate: _lastFilterEndDate,
      ));
    }
  }

  Future<void> _onCreateClockEntry(
    CreateClockEntry event,
    Emitter<AdminDashboardState> emit,
  ) async {
    emit(const AdminDashboardLoading());

    final result = await _clockRepository.createEntry(
      userId: event.userId,
      type: event.type,
      timestamp: event.timestamp ?? DateTime.now(),
      note: event.note,
    );

    if (result is ApiSuccess<ClockEntry>) {
      add(LoadAllClockEntries(
        userId: _lastFilteredUserId,
        startDate: _lastFilterStartDate,
        endDate: _lastFilterEndDate,
      ));
      emit(ClockEntryCreated(entry: result.data, message: 'Pointage créé'));
    } else if (result is ApiFailure) {
      emit(AdminDashboardError(_safeString(result)));
    }
  }

  Future<void> _onFilterClockEntries(
    FilterClockEntries event,
    Emitter<AdminDashboardState> emit,
  ) async {
    if (state is! ClockEntriesLoaded) return;
    final currentState = state as ClockEntriesLoaded;
    var filtered = currentState.entries;

    if (event.userId != null) {
      filtered =
          filtered.where((entry) => entry.userId == event.userId).toList();
    }
    emit(ClockEntriesLoaded(
      entries: currentState.entries,
      filteredEntries: filtered,
      formattedStats: currentState.formattedStats,
      chartData: currentState.chartData,
      currentPage: currentState.currentPage,
      totalCount: currentState.totalCount,
      hasMore: currentState.hasMore,
    ));
  }

  // ... (Méthodes Teams) ...
  Future<void> _onLoadAllTeams(
      LoadAllTeams event, Emitter<AdminDashboardState> emit) async {
    emit(const AdminDashboardLoading());
    final result = await _repository.getAllTeams();
    if (result is ApiSuccess<List<Team>>) {
      emit(TeamsLoaded(teams: result.data));
    } else if (result is ApiFailure) {
      emit(AdminDashboardError(_safeString(result)));
    }
  }

  Future<void> _onUpdateTeam(
      UpdateTeam event, Emitter<AdminDashboardState> emit) async {
    emit(const AdminDashboardLoading());
    final result = await _repository.updateTeam(
        teamId: event.teamId,
        name: event.name,
        description: event.description,
        managerId: event.managerId);

    if (result is ApiSuccess<Team>) {
      add(const LoadAllTeams());
      emit(TeamUpdated(team: result.data, message: 'Équipe mise à jour'));
    } else if (result is ApiFailure) {
      emit(AdminDashboardError(_safeString(result)));
    }
  }

  Future<void> _onLoadAdminHomeSummary(
    LoadAdminHomeSummary event,
    Emitter<AdminDashboardState> emit,
  ) async {
    emit(const AdminDashboardLoading());
    try {
      final results = await Future.wait([
        _repository.getAllUsers(),
        _repository.getAllTeams(),
      ]);

      final userResult = results[0] as ApiResult<List<User>>;
      final teamResult = results[1] as ApiResult<List<Team>>;

      if (userResult is ApiFailure) {
        emit(AdminDashboardError(_safeString(userResult)));
        return;
      }

      final users = (userResult as ApiSuccess<List<User>>).data;
      final teams = (teamResult as ApiSuccess<List<Team>>).data;
      final activeUsers = users.where((u) => u.isActive).length;

      emit(AdminHomeSummaryLoaded(
        userCount: users.length,
        activeUserCount: activeUsers,
        teamCount: teams.length,
        recentClocks: [],
        allUsers: users,
      ));
    } catch (e) {
      emit(AdminDashboardError('Une erreur est survenue lors du chargement du résumé'));
    }
  }

  Future<void> _onLoadTeamKpi(
      LoadTeamKpi event, Emitter<AdminDashboardState> emit) async {
    emit(const AdminDashboardLoading());

    final kpiResult = await _repository.getTeamKpi(
        teamId: event.teamId,
        period: event.period,
        startDate: event.startDate,
        endDate: event.endDate);

    if (kpiResult is ApiFailure) {
      emit(AdminDashboardError(_safeString(kpiResult)));
      return;
    }

    final kpiData = (kpiResult as ApiSuccess<Map<String, dynamic>>).data;

    emit(TeamKpiLoaded(
      kpiData: kpiData,
      teamClocks: [],
      period: event.period,
      membersStatus: {},
    ));
  }

  Future<void> _onDeleteTeam(
      DeleteTeam event, Emitter<AdminDashboardState> emit) async {
    emit(const AdminDashboardLoading());
    final result = await _repository.deleteTeam(event.teamId);
    if (result is ApiSuccess) {
      add(const LoadAllTeams());
      emit(const TeamDeleted('Équipe supprimée'));
    } else if (result is ApiFailure) {
      emit(AdminDashboardError(_safeString(result)));
      await Future.delayed(const Duration(milliseconds: 100));
      add(const LoadAllTeams());
    }
  }

  Future<void> _onAddMemberToTeam(
      AddMemberToTeam event, Emitter<AdminDashboardState> emit) async {
    emit(const AdminDashboardLoading());
    final result =
        await _repository.addMemberToTeam(event.teamId, event.userId);

    if (result is ApiSuccess) {
      add(const LoadAllTeams());
      emit(const TeamMemberOperationSuccess("Membre ajouté avec succès"));
    } else if (result is ApiFailure) {
      emit(AdminDashboardError(_safeString(result)));
      await Future.delayed(const Duration(milliseconds: 100));
      add(const LoadAllTeams());
    }
  }

  Future<void> _onRemoveMemberFromTeam(
      RemoveMemberFromTeam event, Emitter<AdminDashboardState> emit) async {
    emit(const AdminDashboardLoading());
    final result =
        await _repository.removeMemberFromTeam(event.teamId, event.userId);

    if (result is ApiSuccess) {
      add(const LoadAllTeams());
      emit(const TeamMemberOperationSuccess("Membre retiré avec succès"));
    } else if (result is ApiFailure) {
      emit(AdminDashboardError(_safeString(result)));
      await Future.delayed(const Duration(milliseconds: 100));
      add(const LoadAllTeams());
    }
  }

  Future<void> _onLoadGlobalStats(
    LoadGlobalStats event,
    Emitter<AdminDashboardState> emit,
  ) async {
    emit(const AdminDashboardLoading());

    try {
      final startDate = event.startDate ?? DateTime.now();
      final endDate = event.endDate ?? DateTime.now();

      final results = await Future.wait([
        _repository.getAllUsers(),
        _repository.getAllTeams(),
        _repository.getGlobalClocks(
          startDate: startDate,
          endDate: endDate,
        ),
      ]);

      final usersResult = results[0] as ApiResult<List<User>>;
      final teamsResult = results[1] as ApiResult<List<Team>>;
      final clocksResult = results[2] as ApiResult<List<dynamic>>;

      if (usersResult is ApiFailure) {
        emit(AdminDashboardError(_safeString(usersResult)));
        return;
      }

      if (clocksResult is ApiFailure) {
        emit(AdminDashboardError(_safeString(clocksResult)));
        return;
      }

      final users = (usersResult as ApiSuccess<List<User>>).data;
      final teams = (teamsResult as ApiSuccess<List<Team>>).data;
      final clocksList = (clocksResult as ApiSuccess<List<dynamic>>).data;

      final managers = users.where((u) => u.role == UserRole.manager).length;
      final employees = users.where((u) => u.role == UserRole.employee).length;

      List<ClockEntry> allGlobalEntries = [];
      
      for (var clockJson in clocksList) {
        try {
          final json = clockJson as Map<String, dynamic>;
          final typeStr = json['type'] as String?;
          final clockType = typeStr == 'OUT' ? ClockType.clockOut : ClockType.clockIn;
          final timestamp = DateTime.parse(json['timestamp'] as String);
          
          allGlobalEntries.add(ClockEntry(
            id: json['id'] as String,
            userId: json['user'] as String,
            type: clockType,
            timestamp: timestamp.toUtc(),
            note: json['note'] as String?,
          ));
        } catch (_) {}
      }

      final groupByMonth = event.period == 'year';
      final groupedData = HourCalculator.calculateGroupedHours(allGlobalEntries,
          groupByMonth: groupByMonth);

      final sortedKeys = groupedData.keys.toList()..sort();
      List<Map<String, dynamic>> chartData = [];

      for (var date in sortedKeys) {
        final hours = groupedData[date]!;
        final label = groupByMonth
            ? DateFormat('MMM').format(date)
            : DateFormat('dd/MM').format(date);
        chartData.add({'label': label, 'hours': hours});
      }

      final globalArrival =
          _calculateAverageTime(allGlobalEntries, ClockType.clockIn);
      final globalDeparture =
          _calculateAverageTime(allGlobalEntries, ClockType.clockOut);

      final teamHoursAvg = <String, double>{};
      final teamArr = <String, String>{};
      final teamDep = <String, String>{};

      for (var team in teams) {
        final memberIds = team.members.map((m) => m.user.id).toSet();
        final teamEntries = allGlobalEntries
            .where((e) => memberIds.contains(e.userId))
            .toList();

        final rawStats = HourCalculator.calculateStats(teamEntries);
        final totalHours = rawStats['Heures Total'] as double? ?? 0.0;

        if (totalHours > 0) {
          final memberCount = team.members.length;
          teamHoursAvg[team.name] =
              memberCount > 0 ? totalHours / memberCount : 0.0;
          teamArr[team.name] =
              _calculateAverageTime(teamEntries, ClockType.clockIn);
          teamDep[team.name] =
              _calculateAverageTime(teamEntries, ClockType.clockOut);
        }
      }

      emit(GlobalStatsLoaded(
        totalEmployees: employees,
        totalManagers: managers,
        avgArrivalGlobal: globalArrival,
        avgDepartureGlobal: globalDeparture,
        teamHoursDistribution: teamHoursAvg,
        teamArrivals: teamArr,
        teamDepartures: teamDep,
        chartData: chartData,
        period: event.period,
      ));
    } catch (e) {
      emit(AdminDashboardError('Une erreur est survenue lors du chargement des statistiques globales'));
    }
  }

  String _calculateAverageTime(List<ClockEntry> entries, ClockType type) {
    if (entries.isEmpty) return '--:--';

    final relevantTimes = <DateTime>[];
    final grouped = <String, List<ClockEntry>>{};

    for (var e in entries) {
      final key = "${DateFormat('yyyyMMdd').format(e.timestamp)}_${e.userId}";
      grouped.putIfAbsent(key, () => []).add(e);
    }

    for (var userDayEntries in grouped.values) {
      if (type == ClockType.clockIn) {
        final ins =
            userDayEntries.where((e) => e.type == ClockType.clockIn).toList();
        if (ins.isNotEmpty) {
          ins.sort((a, b) => a.timestamp.compareTo(b.timestamp));
          relevantTimes.add(ins.first.timestamp);
        }
      } else {
        final outs =
            userDayEntries.where((e) => e.type == ClockType.clockOut).toList();
        if (outs.isNotEmpty) {
          outs.sort((a, b) => b.timestamp.compareTo(a.timestamp));
          relevantTimes.add(outs.first.timestamp);
        }
      }
    }

    if (relevantTimes.isEmpty) return '--:--';

    int totalMinutes = 0;
    for (var t in relevantTimes) {
      totalMinutes += t.hour * 60 + t.minute;
    }

    final avgMinutes = totalMinutes ~/ relevantTimes.length;
    final h = avgMinutes ~/ 60;
    final m = avgMinutes % 60;

    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }
}