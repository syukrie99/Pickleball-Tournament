class Team {
  final String id;
  final String name;
  final String tournamentId;
  final List<String> playerIds;
  final String skillLevel;
  final int matchesPlayed;
  final int matchesWon;
  final int matchesLost;
  final int pointsScored;
  final int pointsConceded;
  final DateTime createdAt;

  Team({
    required this.id,
    required this.name,
    required this.tournamentId,
    required this.playerIds,
    required this.skillLevel,
    this.matchesPlayed = 0,
    this.matchesWon = 0,
    this.matchesLost = 0,
    this.pointsScored = 0,
    this.pointsConceded = 0,
    required this.createdAt,
  });

  int get pointsDifference => pointsScored - pointsConceded;
  double get winPercentage => matchesPlayed > 0 ? matchesWon / matchesPlayed : 0.0;
  int get totalPoints => matchesWon * 3; // 3 points for win

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'tournamentId': tournamentId,
      'playerIds': playerIds,
      'skillLevel': skillLevel,
      'matchesPlayed': matchesPlayed,
      'matchesWon': matchesWon,
      'matchesLost': matchesLost,
      'pointsScored': pointsScored,
      'pointsConceded': pointsConceded,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  static Team fromJson(Map<String, dynamic> json) {
    return Team(
      id: json['id'],
      name: json['name'],
      tournamentId: json['tournamentId'],
      playerIds: List<String>.from(json['playerIds']),
      skillLevel: json['skillLevel'],
      matchesPlayed: json['matchesPlayed'],
      matchesWon: json['matchesWon'],
      matchesLost: json['matchesLost'],
      pointsScored: json['pointsScored'],
      pointsConceded: json['pointsConceded'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }

  Team copyWith({
    int? matchesPlayed,
    int? matchesWon,
    int? matchesLost,
    int? pointsScored,
    int? pointsConceded,
  }) {
    return Team(
      id: id,
      name: name,
      tournamentId: tournamentId,
      playerIds: playerIds,
      skillLevel: skillLevel,
      matchesPlayed: matchesPlayed ?? this.matchesPlayed,
      matchesWon: matchesWon ?? this.matchesWon,
      matchesLost: matchesLost ?? this.matchesLost,
      pointsScored: pointsScored ?? this.pointsScored,
      pointsConceded: pointsConceded ?? this.pointsConceded,
      createdAt: createdAt,
    );
  }
}