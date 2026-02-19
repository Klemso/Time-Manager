import 'package:equatable/equatable.dart';
import '../../../core/models/models.dart';
import '../../../core/models/team.dart';
import '../../time_clock/domain/entities/clock_entry.dart';

abstract class AdminDashboardState extends Equatable {
  const AdminDashboardState();

  @override
  List<Object?> get props => [];
}

class AdminDashboardInitial extends AdminDashboardState {
  const AdminDashboardInitial();
}

class AdminDashboardLoading extends AdminDashboardState {
  const AdminDashboardLoading();
}

class AdminDashboardError extends AdminDashboardState {
  final String message;
  const AdminDashboardError(this.message);
  @override
  List<Object?> get props => [message];
}

// --- Users States ---
class UsersLoaded extends AdminDashboardState {
  final List<User> users;
  final List<User> filteredUsers;

  const UsersLoaded({required this.users, required this.filteredUsers});

  @override
  List<Object?> get props => [users, filteredUsers];
}

class UserUpdated extends AdminDashboardState {
  final User user;
  final String message;
  const UserUpdated({required this.user, required this.message});
  @override
  List<Object?> get props => [user, message];
}

class UserDeleted extends AdminDashboardState {
  final String message;
  const UserDeleted(this.message);
  @override
  List<Object?> get props => [message];
}

// --- Clock Entries States ---
class ClockEntriesLoaded extends AdminDashboardState {
  final List<ClockEntry> entries;
  final List<ClockEntry> filteredEntries;
  final Map<String, dynamic> formattedStats;
  final Map<DateTime, double> chartData;
  final int currentPage;
  final int totalCount;
  final bool hasMore;

  const ClockEntriesLoaded({
    required this.entries,
    required this.filteredEntries,
    required this.formattedStats,
    required this.chartData,
    required this.currentPage,
    required this.totalCount,
    required this.hasMore,
  });

  @override
  List<Object?> get props => [
        entries,
        filteredEntries,
        formattedStats,
        chartData,
        currentPage,
        totalCount,
        hasMore
      ];
}

class ClockEntryUpdated extends AdminDashboardState {
  final ClockEntry entry;
  final String message;
  const ClockEntryUpdated({required this.entry, required this.message});
  @override
  List<Object?> get props => [entry, message];
}

class ClockEntryCreated extends AdminDashboardState {
  final ClockEntry entry;
  final String message;
  const ClockEntryCreated({required this.entry, required this.message});
  @override
  List<Object?> get props => [entry, message];
}

class ClockEntryDeleted extends AdminDashboardState {
  final String message;
  const ClockEntryDeleted(this.message);
  @override
  List<Object?> get props => [message];
}

// --- Teams States ---
class TeamsLoaded extends AdminDashboardState {
  final List<Team> teams;
  const TeamsLoaded({required this.teams});
  @override
  List<Object?> get props => [teams];
}

class TeamCreated extends AdminDashboardState {
  final Team team;
  final String message;
  const TeamCreated({required this.team, required this.message});
  @override
  List<Object?> get props => [team, message];
}

class TeamUpdated extends AdminDashboardState {
  final Team team;
  final String message;
  const TeamUpdated({required this.team, required this.message});
  @override
  List<Object?> get props => [team, message];
}

class TeamDeleted extends AdminDashboardState {
  final String message;
  const TeamDeleted(this.message);
  @override
  List<Object?> get props => [message];
}

class TeamMemberOperationSuccess extends AdminDashboardState {
  final String message;
  const TeamMemberOperationSuccess(this.message);
  @override
  List<Object?> get props => [message];
}

class TeamKpiLoaded extends AdminDashboardState {
  final Map<String, dynamic> kpiData;
  final List<dynamic> teamClocks;
  final String period;
  final Map<String, bool> membersStatus;

  const TeamKpiLoaded({
    required this.kpiData,
    required this.teamClocks,
    required this.period,
    this.membersStatus = const {}, 
  });

  @override
  List<Object?> get props => [kpiData, teamClocks, period, membersStatus];
}

// --- Admin Home ---
class AdminHomeSummaryLoaded extends AdminDashboardState {
  final int userCount;
  final int activeUserCount;
  final int teamCount;
  final List<dynamic> recentClocks;
  final List<User> allUsers;

  const AdminHomeSummaryLoaded({
    required this.userCount,
    required this.activeUserCount,
    required this.teamCount,
    required this.recentClocks,
    required this.allUsers,
  });

  @override
  List<Object?> get props =>
      [userCount, activeUserCount, teamCount, recentClocks, allUsers];
}

class GlobalStatsLoaded extends AdminDashboardState {
  final int totalEmployees;
  final int totalManagers;
  final String avgArrivalGlobal;
  final String avgDepartureGlobal;
  final Map<String, double> teamHoursDistribution;
  final Map<String, String> teamArrivals;
  final Map<String, String> teamDepartures;
  final List<Map<String, dynamic>> chartData;
  final String period;

  const GlobalStatsLoaded({
    required this.totalEmployees,
    required this.totalManagers,
    required this.avgArrivalGlobal,
    required this.avgDepartureGlobal,
    required this.teamHoursDistribution,
    required this.teamArrivals,
    required this.teamDepartures,
    required this.chartData,
    required this.period,
  });

  @override
  List<Object?> get props => [
        totalEmployees,
        totalManagers,
        avgArrivalGlobal,
        avgDepartureGlobal,
        teamHoursDistribution,
        teamArrivals,
        teamDepartures,
        chartData,
        period
      ];
}
