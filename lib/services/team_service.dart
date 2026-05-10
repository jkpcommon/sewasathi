import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import '../models/team_model.dart';
import '../models/user_model.dart';
import 'auth_service.dart';

class QuickTaskTeamDefaults {
  final List<String> teamNames;
  final String? defaultTeamName;
  final String? currentUserRole;

  const QuickTaskTeamDefaults({
    required this.teamNames,
    required this.defaultTeamName,
    required this.currentUserRole,
  });
}

class TeamService {
  static bool _isTeamLeadRole(String? role) {
    final normalized = role?.trim().toLowerCase().replaceAll('_', ' ');
    return normalized == 'team lead';
  }

  static Future<List<dynamic>> _fetchRawTeamsRows() async {
    final response = await http.get(
      Uri.parse('${AuthService.baseUrl}/api/teams'),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to load teams');
    }

    final data = json.decode(response.body);
    if (data is List) {
      return data;
    }

    throw Exception('Unexpected teams response format');
  }

  /// Fetch a team and all its members by team_id
  static Future<TeamModel?> fetchTeamWithMembers(int teamId) async {
    final url = Uri.parse('${AuthService.baseUrl}/api/teams?team_id=$teamId');
    final response = await http.get(url);
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      if (data is List && data.isNotEmpty) {
        // Each row is a member of the team
        return TeamModel.fromJsonList(List<Map<String, dynamic>>.from(data));
      }
      return null;
    } else {
      throw Exception('Failed to fetch team with members');
    }
  }

  static Future<void> updateTeam(
    TeamModel team, {
    Map<UserModel, String>? memberRoles,
  }) async {
    final url = Uri.parse('${AuthService.baseUrl}/api/teams/${team.teamId}');
    final teamMembers =
        team.members
            ?.map(
              (user) => {
                'team_member': user.username,
                'team_role': memberRoles?[user] ?? user.role ?? '',
              },
            )
            .toList();
    final body = {
      'team_name': team.teamName,
      'team_description': team.teamDescription,
      'team_role': team.teamRole,
      'team_remarks': team.teamRemarks,
      'team_members': teamMembers,
    };
    final response = await http.put(
      url,
      headers: {'Content-Type': 'application/json'},
      body: json.encode(body),
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to update team');
    }
  }

  /// Update only the team_role for one (team_id, team_member) row.
  static Future<bool> updateMemberRole({
    required int teamId,
    required String teamMember,
    required String teamRole,
  }) async {
    final url = Uri.parse(
      '${AuthService.baseUrl}/api/teams/$teamId/member-role',
    );
    final response = await http.patch(
      url,
      headers: {'Content-Type': 'application/json'},
      body: json.encode({'team_member': teamMember, 'team_role': teamRole}),
    );
    return response.statusCode == 200;
  }

  static Future<void> deleteTeam(int teamId) async {
    final url = Uri.parse('${AuthService.baseUrl}/api/teams/$teamId');
    final response = await http.delete(url);
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete team');
    }
  }

  static Future<bool> createTeam({
    required String teamName,
    required String teamDescription,
    required String teamRole,
    required String teamRemarks,
    required List<UserModel> teamMembers,
    Map<UserModel, String>? memberRoles,
  }) async {
    final url = Uri.parse('${AuthService.baseUrl}/api/teams');
    final members =
        teamMembers
            .map(
              (user) => {
                'team_member_id': user.userid,
                'team_member': user.username,
                'team_role': memberRoles?[user] ?? user.role ?? '',
              },
            )
            .toList();
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        'team_name': teamName,
        'team_description': teamDescription,
        'team_role': teamRole,
        'team_remarks': teamRemarks,
        'team_members': members,
      }),
    );
    print(
      'DEBUG: createTeam response status = ${response.statusCode}, body = ${response.body}',
    );
    return response.statusCode == 201;
  }

  static Future<List<TeamModel>> fetchAllTeams() async {
    final response = await http.get(
      Uri.parse('${AuthService.baseUrl}/api/teams'),
    );
    if (response.statusCode == 200) {
      final List<dynamic> data = json.decode(response.body);
      // Group rows by team_id
      final Map<int, List<Map<String, dynamic>>> grouped = {};
      for (final row in data) {
        final teamId =
            row['team_id'] is int
                ? row['team_id']
                : int.tryParse(row['team_id']?.toString() ?? '');
        if (teamId == null) continue;
        grouped.putIfAbsent(teamId, () => []).add(row);
      }
      // Build TeamModel for each group, aggregate members
      return grouped.values.map((rows) {
        final first = rows.first;
        final members =
            rows
                .map((r) => r['team_member']?.toString() ?? '')
                .where((m) => m.isNotEmpty)
                .toList();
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
          teamMember: members.join(', '),
        );
      }).toList();
    } else {
      throw Exception('Failed to load teams');
    }
  }

  /// Get the Team Lead username for a specific team by team name
  static Future<String?> getTeamLeadUsername(String teamName) async {
    try {
      final teams = await fetchAllTeams();
      final team = teams.firstWhere(
        (t) => (t.teamName ?? '').toLowerCase() == teamName.toLowerCase(),
        orElse: () => TeamModel(),
      );
      if (team.members != null && team.members!.isNotEmpty) {
        // Find member with role = 'Team Lead'
        final teamLead = team.members!.firstWhere(
          (m) => (m.role ?? '').toLowerCase() == 'team lead',
          orElse: () => team.members!.first,
        );
        return teamLead.username;
      }
      return null;
    } catch (e) {
      debugPrint('Error getting team lead: $e');
      return null;
    }
  }

  /// Fetch team members for specific team names only (more memory efficient)
  static Future<Map<String, List<String>>> fetchTeamMembersForTeams(
    List<String> teamNames,
  ) async {
    final result = <String, List<String>>{};

    try {
      // Query backend for each team name
      for (final teamName in teamNames) {
        try {
          final url = Uri.parse(
            '${AuthService.baseUrl}/api/teams?team_name=${Uri.encodeComponent(teamName)}',
          );
          final response = await http.get(url);

          if (response.statusCode == 200) {
            final List<dynamic> data = json.decode(response.body);
            final members = <String>[];

            for (final row in data) {
              final member = row['team_member']?.toString() ?? '';
              if (member.isNotEmpty && !members.contains(member)) {
                members.add(member);
              }
            }

            if (members.isNotEmpty) {
              result[teamName] = members;
            }
          }
        } catch (e) {
          debugPrint('Error fetching team $teamName: $e');
          continue;
        }
      }

      return result;
    } catch (e) {
      debugPrint('Error in fetchTeamMembersForTeams: $e');
      return result;
    }
  }

  static Future<QuickTaskTeamDefaults> fetchQuickTaskTeamDefaults({
    required String userName,
    int? authLevel,
  }) async {
    final rows = await _fetchRawTeamsRows();
    final matchingRows =
        rows.where((row) {
          final member = row['team_member']?.toString().trim().toLowerCase();
          return member == userName.trim().toLowerCase();
        }).toList();

    final preferredRows =
        (authLevel == 2 ||
                matchingRows.any(
                  (row) => _isTeamLeadRole(row['team_role']?.toString()),
                ))
            ? matchingRows
                .where((row) => _isTeamLeadRole(row['team_role']?.toString()))
                .toList()
            : matchingRows;

    final fallbackRows =
        preferredRows.isNotEmpty ? preferredRows : matchingRows;

    final teamNames =
        fallbackRows
            .map((row) => row['team_name']?.toString().trim() ?? '')
            .where((teamName) => teamName.isNotEmpty)
            .toSet()
            .toList()
          ..sort();

    String? resolvedDefaultTeam;
    String? resolvedRole;

    if (teamNames.isNotEmpty) {
      resolvedDefaultTeam = teamNames.first;
      final selectedRow = fallbackRows.firstWhere(
        (row) =>
            (row['team_name']?.toString().trim() ?? '').toLowerCase() ==
            resolvedDefaultTeam!.toLowerCase(),
        orElse: () => null,
      );
      resolvedRole = selectedRow?['team_role']?.toString().trim();
    }

    return QuickTaskTeamDefaults(
      teamNames: teamNames,
      defaultTeamName: resolvedDefaultTeam,
      currentUserRole: resolvedRole,
    );
  }

  static Future<String?> fetchUserRoleInTeam(
    String userName,
    String teamName,
  ) async {
    final rows = await _fetchRawTeamsRows();
    for (final row in rows) {
      final member = row['team_member']?.toString().trim().toLowerCase();
      final currentTeamName = row['team_name']?.toString().trim().toLowerCase();
      if (member == userName.trim().toLowerCase() &&
          currentTeamName == teamName.trim().toLowerCase()) {
        final role = row['team_role']?.toString().trim();
        return role != null && role.isNotEmpty ? role : null;
      }
    }
    return null;
  }

  /// Fetch all team members for a specific user (all users in the same team(s))
  static Future<Set<String>> fetchTeamMembersForUser(String userName) async {
    try {
      final teams = await fetchAllTeams();
      final teamMembersSet = <String>{};

      // Find all teams where this user is a member
      for (final team in teams) {
        if (team.members != null) {
          // Check if the user is in this team
          final isUserInTeam = team.members!.any(
            (m) => (m.username ?? '').toLowerCase() == userName.toLowerCase(),
          );

          if (isUserInTeam) {
            // Add all members of this team to the set
            for (final member in team.members!) {
              if (member.username.isNotEmpty) {
                teamMembersSet.add(member.username);
              }
            }
          }
        }
      }

      return teamMembersSet;
    } catch (e) {
      debugPrint('Error fetching team members for user $userName: $e');
      return {userName}; // Return at least the user themselves
    }
  }
}
