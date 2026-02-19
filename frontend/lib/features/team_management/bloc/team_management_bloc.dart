import 'package:flutter_bloc/flutter_bloc.dart';
import '../repositories/team_repository.dart';
import '../../../core/models/team.dart';

// Events
abstract class TeamManagementEvent {}

class LoadTeams extends TeamManagementEvent {}

class CreateTeam extends TeamManagementEvent {
  final String name;
  final String description;
  final String? managerId;

  CreateTeam({
    required this.name,
    required this.description,
    this.managerId,
  });
}

class AddTeamMember extends TeamManagementEvent {
  final String teamId;
  final String userId;

  AddTeamMember({required this.teamId, required this.userId});
}

class RemoveTeamMember extends TeamManagementEvent {
  final String teamId;
  final String userId;

  RemoveTeamMember({required this.teamId, required this.userId});
}

class UpdateTeam extends TeamManagementEvent {
  final String teamId;
  final String? name;
  final String? description;

  UpdateTeam({required this.teamId, this.name, this.description});
}

class DeleteTeam extends TeamManagementEvent {
  final String teamId;

  DeleteTeam({required this.teamId});
}

class ResetTeamManagement extends TeamManagementEvent {}

// States
abstract class TeamManagementState {}

class TeamManagementInitial extends TeamManagementState {}

class TeamManagementLoading extends TeamManagementState {}

class TeamsLoaded extends TeamManagementState {
  final List<Team> teams;

  TeamsLoaded({required this.teams});
}

class TeamManagementLoaded extends TeamManagementState {
  final List<Team> teams;

  TeamManagementLoaded({required this.teams});
}

class TeamCreatedSuccess extends TeamManagementState {
  final Team team;

  TeamCreatedSuccess({required this.team});
}

class TeamMemberAddedSuccess extends TeamManagementState {}

class TeamMemberRemovedSuccess extends TeamManagementState {}

class TeamUpdatedSuccess extends TeamManagementState {
  final Team team;

  TeamUpdatedSuccess({required this.team});
}

class TeamDeletedSuccess extends TeamManagementState {}

class TeamManagementError extends TeamManagementState {
  final String message;

  TeamManagementError({required this.message});
}

// BLoC
class TeamManagementBloc
    extends Bloc<TeamManagementEvent, TeamManagementState> {
  final TeamRepository _repository;

  TeamManagementBloc({required TeamRepository repository})
      : _repository = repository,
        super(TeamManagementInitial()) {
    on<LoadTeams>(_onLoadTeams);
    on<CreateTeam>(_onCreateTeam);
    on<AddTeamMember>(_onAddTeamMember);
    on<RemoveTeamMember>(_onRemoveTeamMember);
    on<UpdateTeam>(_onUpdateTeam);
    on<DeleteTeam>(_onDeleteTeam);
    on<ResetTeamManagement>(_onResetTeamManagement);
  }

  Future<void> _onLoadTeams(
    LoadTeams event,
    Emitter<TeamManagementState> emit,
  ) async {
    try {
      emit(TeamManagementLoading());
      final teams = await _repository.getTeams();
      emit(TeamsLoaded(teams: teams));
    } catch (e) {
      emit(TeamManagementError(message: e.toString()));
    }
  }

  Future<void> _onCreateTeam(
    CreateTeam event,
    Emitter<TeamManagementState> emit,
  ) async {
    try {
      emit(TeamManagementLoading());
      final team = await _repository.createTeam(
        name: event.name,
        description: event.description,
        managerId: event.managerId,
      );
      emit(TeamCreatedSuccess(team: team));
    } catch (e) {
      emit(TeamManagementError(message: e.toString()));
    }
  }

  Future<void> _onAddTeamMember(
    AddTeamMember event,
    Emitter<TeamManagementState> emit,
  ) async {
    try {
      emit(TeamManagementLoading());
      await _repository.addTeamMember(
        teamId: event.teamId,
        userId: event.userId,
      );
      emit(TeamMemberAddedSuccess());
    } catch (e) {
      emit(TeamManagementError(message: e.toString()));
    }
  }

  Future<void> _onRemoveTeamMember(
    RemoveTeamMember event,
    Emitter<TeamManagementState> emit,
  ) async {
    try {
      emit(TeamManagementLoading());
      await _repository.removeTeamMember(
        teamId: event.teamId,
        userId: event.userId,
      );
      emit(TeamMemberRemovedSuccess());
    } catch (e) {
      emit(TeamManagementError(message: e.toString()));
    }
  }

  Future<void> _onUpdateTeam(
    UpdateTeam event,
    Emitter<TeamManagementState> emit,
  ) async {
    try {
      emit(TeamManagementLoading());
      final team = await _repository.updateTeam(
        teamId: event.teamId,
        name: event.name,
        description: event.description,
      );
      emit(TeamUpdatedSuccess(team: team));
    } catch (e) {
      emit(TeamManagementError(message: e.toString()));
    }
  }

  Future<void> _onDeleteTeam(
    DeleteTeam event,
    Emitter<TeamManagementState> emit,
  ) async {
    try {
      emit(TeamManagementLoading());
      await _repository.deleteTeam(event.teamId);
      emit(TeamDeletedSuccess());
    } catch (e) {
      emit(TeamManagementError(message: e.toString()));
    }
  }

  void _onResetTeamManagement(
    ResetTeamManagement event,
    Emitter<TeamManagementState> emit,
  ) {
    emit(TeamManagementInitial());
  }
}
