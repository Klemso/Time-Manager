class TeamKpi {
  final String teamId;
  final String teamName;
  final String teamDescription;
  final String managerId;
  final String managerUsername;
  final String managerFirstName;
  final String managerLastName;
  final String managerEmail;
  final int teamMembersCount;
  final double totalHours;
  final int totalMinutes;
  final int daysWorked;
  final int entriesCount;
  final double averageHoursPerMember;
  final double latenessRate;
  final String period;
  final List<MemberKpi> members;

  TeamKpi({
    required this.teamId,
    required this.teamName,
    required this.teamDescription,
    required this.managerId,
    required this.managerUsername,
    this.managerFirstName = '',
    this.managerLastName = '',
    required this.managerEmail,
    required this.teamMembersCount,
    required this.totalHours,
    required this.totalMinutes,
    required this.daysWorked,
    required this.entriesCount,
    required this.averageHoursPerMember,
    required this.latenessRate,
    required this.period,
    required this.members,
  });

  factory TeamKpi.fromJson(Map<String, dynamic> json) {
    final manager = json['manager'] as Map<String, dynamic>? ?? {};
    final team = json['team'] as Map<String, dynamic>? ?? {};
    final kpi = json['kpi'] as Map<String, dynamic>? ?? {};
    final membersJson = kpi['members'] as List<dynamic>? ?? [];

    return TeamKpi(
      teamId: team['id'] as String? ?? '',
      teamName: team['name'] as String? ?? '',
      teamDescription: team['description'] as String? ?? '',
      managerId: manager['id'] as String? ?? '',
      managerUsername: (team['manager_username'] as String?) ??
          (manager['username'] as String? ?? ''),
      managerFirstName: team['manager_first_name'] as String? ?? '',
      managerLastName: team['manager_last_name'] as String? ?? '',
      managerEmail: manager['email'] as String? ?? '',
      teamMembersCount: (kpi['team_members_count'] as num?)?.toInt() ?? 0,
      totalHours: (kpi['total_hours'] as num?)?.toDouble() ?? 0.0,
      totalMinutes: (kpi['total_minutes'] as num?)?.toInt() ?? 0,
      daysWorked: (kpi['days_worked'] as num?)?.toInt() ?? 0,
      entriesCount: (kpi['entries_count'] as num?)?.toInt() ?? 0,
      averageHoursPerMember:
          (kpi['average_hours_per_member'] as num?)?.toDouble() ?? 0.0,
      latenessRate: (kpi['lateness_rate'] as num?)?.toDouble() ?? 0.0,
      period: json['period'] as String? ?? 'week',
      members: membersJson
          .map((m) => MemberKpi.fromJson(m as Map<String, dynamic>))
          .toList(),
    );
  }
}

class MemberKpi {
  final String userId;
  final String username;
  final String email;
  final String firstName;
  final String lastName;
  final double totalHours;
  final int totalMinutes;
  final int daysWorked;
  final int entriesCount;
  final double latenessRate;

  MemberKpi({
    required this.userId,
    required this.username,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.totalHours,
    required this.totalMinutes,
    required this.daysWorked,
    required this.entriesCount,
    required this.latenessRate,
  });

  factory MemberKpi.fromJson(Map<String, dynamic> json) {
    return MemberKpi(
      userId: json['user_id'] as String? ?? '',
      username: json['username'] as String? ?? '',
      email: json['email'] as String? ?? '',
      firstName: json['first_name'] as String? ?? '',
      lastName: json['last_name'] as String? ?? '',
      totalHours: (json['total_hours'] as num?)?.toDouble() ?? 0.0,
      totalMinutes: (json['total_minutes'] as num?)?.toInt() ?? 0,
      daysWorked: (json['days_worked'] as num?)?.toInt() ?? 0,
      entriesCount: (json['entries_count'] as num?)?.toInt() ?? 0,
      latenessRate: (json['lateness_rate'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
