import 'package:equatable/equatable.dart';
import '../../../core/models/models.dart';

abstract class AdminDashboardEvent extends Equatable {
  const AdminDashboardEvent();

  @override
  List<Object?> get props => [];
}

class LoadAllUsers extends AdminDashboardEvent {
  const LoadAllUsers();
}

class UpdateUser extends AdminDashboardEvent {
  final String userId;
  final String? email;
  final String? firstName;
  final String? lastName;
  final String? phone;
  final UserRole? role;
  final bool? isActive;
  final String? password;

  const UpdateUser({
    required this.userId,
    this.email,
    this.firstName,
    this.lastName,
    this.phone,
    this.role,
    this.isActive,
    this.password,
  });

  @override
  List<Object?> get props => [userId, email, firstName, lastName, phone, role, isActive, password];
}

class DeleteUser extends AdminDashboardEvent {
  final String userId;

  const DeleteUser({required this.userId});

  @override
  List<Object?> get props => [userId];
}

class ReactivateUser extends AdminDashboardEvent {
  final String userId;

  const ReactivateUser({required this.userId});

  @override
  List<Object?> get props => [userId];
}

class FilterUsers extends AdminDashboardEvent {
  final String query;

  const FilterUsers({required this.query});

  @override
  List<Object?> get props => [query];
}

class LoadAllClockEntries extends AdminDashboardEvent {
  final String? userId;
  final DateTime? startDate;
  final DateTime? endDate;
  final int page;
  final int pageSize;

  const LoadAllClockEntries({
    this.userId,
    this.startDate,
    this.endDate,
    this.page = 1,
    this.pageSize = 20,
  });

  @override
  List<Object?> get props => [userId, startDate, endDate, page, pageSize];
}

class UpdateClockEntry extends AdminDashboardEvent {
  final String clockId;
  final DateTime? timestamp;
  final ClockType? type;
  final String? note;

  const UpdateClockEntry({
    required this.clockId,
    this.timestamp,
    this.type,
    this.note,
  });

  @override
  List<Object?> get props => [clockId, timestamp, type, note];
}

class DeleteClockEntry extends AdminDashboardEvent {
  final String clockId;

  const DeleteClockEntry({required this.clockId});

  @override
  List<Object?> get props => [clockId];
}

class CreateClockEntry extends AdminDashboardEvent {
  final String userId;
  final ClockType type;
  final DateTime? timestamp;
  final String? note;

  const CreateClockEntry({
    required this.userId,
    required this.type,
    this.timestamp,
    this.note,
  });

  @override
  List<Object?> get props => [userId, type, timestamp, note];
}

class FilterClockEntries extends AdminDashboardEvent {
  final String? userId;
  final DateTime? startDate;
  final DateTime? endDate;

  const FilterClockEntries({
    this.userId,
    this.startDate,
    this.endDate,
  });

  @override
  List<Object?> get props => [userId, startDate, endDate];
}

class LoadAllTeams extends AdminDashboardEvent {
  const LoadAllTeams();
}

class CreateTeam extends AdminDashboardEvent {
  final String name;
  final String? description;
  final String? managerId;

  const CreateTeam({
    required this.name,
    this.description,
    this.managerId,
  });

  @override
  List<Object?> get props => [name, description, managerId];
}

class LoadAdminHomeSummary extends AdminDashboardEvent {
  const LoadAdminHomeSummary();
}

class AddMemberToTeam extends AdminDashboardEvent {
  final String teamId;
  final String userId;
  const AddMemberToTeam({required this.teamId, required this.userId});
  @override
  List<Object> get props => [teamId, userId];
}

class RemoveMemberFromTeam extends AdminDashboardEvent {
  final String teamId;
  final String userId;
  const RemoveMemberFromTeam({required this.teamId, required this.userId});
  @override
  List<Object> get props => [teamId, userId];
}

class UpdateTeam extends AdminDashboardEvent {
  final String teamId;
  final String? name;
  final String? description;
  final String? managerId;

  const UpdateTeam({
    required this.teamId,
    this.name,
    this.description,
    this.managerId,
  });

  @override
  List<Object?> get props => [teamId, name, description, managerId];
}

class DeleteTeam extends AdminDashboardEvent {
  final String teamId;

  const DeleteTeam({required this.teamId});

  @override
  List<Object?> get props => [teamId];
}

class LoadGlobalStats extends AdminDashboardEvent {
  final DateTime? startDate;
  final DateTime? endDate;
  final String period;

  const LoadGlobalStats({
    this.startDate,
    this.endDate,
    this.period = 'month',
  });

  @override
  List<Object?> get props => [startDate, endDate, period];
}

class LoadTeamKpi extends AdminDashboardEvent {
  final String? teamId;
  final String period;
  final DateTime? startDate;
  final DateTime? endDate;

  const LoadTeamKpi({
    this.teamId,
    this.period = 'month',
    this.startDate,
    this.endDate,
  });

  @override
  List<Object?> get props => [teamId, period, startDate, endDate];
}