import 'user_model.dart';

class TeamModel {
  final int? teamId;
  final String? teamName;
  final String? teamDescription;
  final String? teamRole;
  final String? teamRemarks;
  final int? teamMemberId;
  final String? teamMember;
  final String? createdAt;
  final String? updatedAt;
  final List<UserModel>? members;

  TeamModel({
    this.teamId,
    this.teamName,
    this.teamDescription,
    this.teamRole,
    this.teamRemarks,
    this.teamMemberId,
    this.teamMember,
    this.createdAt,
    this.updatedAt,
    this.members,
  });

  Map<String, dynamic> toJson() {
    return {
      'team_id': teamId,
      'team_name': teamName,
      'team_description': teamDescription,
      'team_role': teamRole,
      'team_remarks': teamRemarks,
      'team_member_id': teamMemberId,
      'team_member': teamMember,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'members': members?.map((u) => u.toJson()).toList(),
    };
  }

  factory TeamModel.fromJson(Map<String, dynamic> json) {
    return TeamModel(
      teamId:
          json['team_id'] is int
              ? json['team_id']
              : int.tryParse(json['team_id']?.toString() ?? ''),
      teamName: json['team_name'] as String?,
      teamDescription: json['team_description'] as String?,
      teamRole: json['team_role'] as String?,
      teamRemarks: json['team_remarks'] as String?,
      teamMemberId:
          json['team_member_id'] is int
              ? json['team_member_id']
              : int.tryParse(json['team_member_id']?.toString() ?? ''),
      teamMember: json['team_member'] as String?,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
      members:
          json['members'] != null
              ? (json['members'] as List)
                  .map((u) => UserModel.fromJson(u))
                  .toList()
              : null,
    );
  }

  /// Factory to create a TeamModel from a list of rows (for multi-member teams)
  static TeamModel fromJsonList(List<Map<String, dynamic>> rows) {
    if (rows.isEmpty) return TeamModel();
    final first = rows.first;
    return TeamModel(
      teamId:
          first['team_id'] is int
              ? first['team_id']
              : int.tryParse(first['team_id']?.toString() ?? ''),
      teamName: first['team_name'] as String?,
      teamDescription: first['team_description'] as String?,
      teamRole: first['team_role'] as String?,
      teamRemarks: first['team_remarks'] as String?,
      createdAt: first['created_at'] as String?,
      updatedAt: first['updated_at'] as String?,
      members:
          rows
              .map(
                (row) => UserModel(
                  userid:
                      row['team_member_id'] is int
                          ? row['team_member_id']
                          : int.tryParse(
                            row['team_member_id']?.toString() ?? '',
                          ),
                  username: row['team_member']?.toString() ?? '',
                  email: row['email']?.toString() ?? '',
                  role: row['team_role']?.toString(),
                ),
              )
              .toList(),
    );
  }
}
