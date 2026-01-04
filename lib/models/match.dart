import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

enum MatchStatus { scheduled, inProgress, completed, cancelled }

class Match {
  final String id;
  final String tournamentId;

  final String team1Id;
  final String team2Id;

  final String team1Name;
  final String team2Name;

  final DateTime scheduledTime;
  final String court;

  final int team1Score;
  final int team2Score;

  final MatchStatus status;

  final String? winnerId;
  final String? refereeId;

  final Duration? duration;
  final DateTime? completedAt;

  final int? round;
  final int? matchNumber;

  Match({
    required this.id,
    required this.tournamentId,
    required this.team1Id,
    required this.team2Id,
    required this.team1Name,
    required this.team2Name,
    required this.scheduledTime,
    required this.court,
    this.team1Score = 0,
    this.team2Score = 0,
    required this.status,
    this.winnerId,
    this.refereeId,
    this.duration,
    this.completedAt,
    this.round,
    this.matchNumber,
  });

  bool get isCompleted => status == MatchStatus.completed;
  bool get isInProgress => status == MatchStatus.inProgress;

  String? get winnerName =>
      winnerId == team1Id
          ? team1Name
          : winnerId == team2Id
          ? team2Name
          : null;

  String get scoreString => "$team1Score - $team2Score";

  // ---------- SAFE HELPERS ----------
  static DateTime _parseDate(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.parse(value);
    throw Exception("Invalid date format");
  }

  static int _safeInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is num) return value.toInt();
    return 0;
  }

  // ---------- FROM JSON ----------
  static Match fromJson(Map<String, dynamic> json) {
    return Match(
      id: (json['id'] ?? '').toString(),
      tournamentId: (json['tournamentId'] ?? '').toString(),

      team1Id: (json['team1Id'] ?? '').toString(),
      team2Id: (json['team2Id'] ?? '').toString(),

      team1Name: (json['team1Name'] ?? 'Team 1').toString(),
      team2Name: (json['team2Name'] ?? 'Team 2').toString(),

      scheduledTime: _parseDate(json['scheduledTime']),
      court: (json['court'] ?? 'Court TBA').toString(),

      // ⭐️ SAFE INT
      team1Score: _safeInt(json['team1Score']),
      team2Score: _safeInt(json['team2Score']),

      // ⭐️ SAFE STATUS
      status: MatchStatus.values.firstWhere(
            (e) =>
        e.name.toLowerCase() ==
            (json['status'] ?? 'scheduled').toString().toLowerCase(),
        orElse: () => MatchStatus.scheduled,
      ),

      winnerId: json['winnerId']?.toString(),
      refereeId: json['refereeId']?.toString(),

      duration: json['duration'] != null
          ? Duration(minutes: _safeInt(json['duration']))
          : null,

      completedAt:
      json['completedAt'] != null ? _parseDate(json['completedAt']) : null,

      round: json['round'] != null ? _safeInt(json['round']) : null,
      matchNumber:
      json['matchNumber'] != null ? _safeInt(json['matchNumber']) : null,
    );
  }

  // ---------- TO JSON ----------
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'tournamentId': tournamentId,
      'team1Id': team1Id,
      'team2Id': team2Id,
      'team1Name': team1Name,
      'team2Name': team2Name,
      'scheduledTime': Timestamp.fromDate(scheduledTime),
      'court': court,
      'team1Score': team1Score,
      'team2Score': team2Score,
      'status': status.name,
      'winnerId': winnerId,
      'refereeId': refereeId,
      'duration': duration?.inMinutes,
      'completedAt':
      completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'round': round,
      'matchNumber': matchNumber,
    };
  }
}

// ---------- UI ----------
extension MatchStatusExtension on MatchStatus {
  String get displayName {
    switch (this) {
      case MatchStatus.scheduled:
        return 'Scheduled';
      case MatchStatus.inProgress:
        return 'In Progress';
      case MatchStatus.completed:
        return 'Completed';
      case MatchStatus.cancelled:
        return 'Cancelled';
    }
  }

  Color get color {
    switch (this) {
      case MatchStatus.scheduled:
        return Colors.blue;
      case MatchStatus.inProgress:
        return Colors.orange;
      case MatchStatus.completed:
        return Colors.green;
      case MatchStatus.cancelled:
        return Colors.red;
    }
  }
}
//change this