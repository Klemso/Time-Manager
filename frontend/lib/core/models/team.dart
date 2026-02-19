import 'user.dart';

class Team {
  final String id;
  final String name;
  final String description;
  final User? manager;
  final String? managerId;
  final List<TeamMember> members;

  Team({
    required this.id,
    required this.name,
    required this.description,
    this.manager,
    this.managerId,
    this.members = const [],
  });

  factory Team.fromJson(Map<String, dynamic> json) {
    User? managerObj;
    String? managerId;
    
    if (json['manager'] != null) {
      if (json['manager'] is String) {
        managerId = json['manager'] as String;
      } else if (json['manager'] is Map<String, dynamic>) {
        managerObj = User.fromJson(json['manager'] as Map<String, dynamic>);
        managerId = managerObj.id;
      }
    }

    return Team(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      manager: managerObj,
      managerId: managerId,
      members: (json['members'] as List<dynamic>?)
              ?.map((m) => TeamMember.fromJson(m as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'manager': managerId ?? manager?.id,
      'members': members.map((m) => m.toJson()).toList(),
    };
  }
}

class TeamMember {
  final String id;
  final User user;
  final String? role;

  TeamMember({
    required this.id,
    required this.user,
    this.role,
  });

  factory TeamMember.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> userJson;
    String memberId;
    
    if (json.containsKey('user') && json['user'] is Map<String, dynamic>) {
      userJson = json['user'] as Map<String, dynamic>;
      memberId = json['id'] as String? ?? userJson['id'] as String;
    } else {
      userJson = json;
      memberId = json['id'] as String;
    }
    
    return TeamMember(
      id: memberId,
      user: User.fromJson(userJson),
      role: json['role'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user': user.toJson(),
      if (role != null) 'role': role,
    };
  }
}
