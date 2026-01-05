import 'package:cloud_firestore/cloud_firestore.dart';

enum TournamentStatus { upcoming, ongoing, completed }

class Tournament {
  final String id;
  final String name;
  final String location;
  final DateTime startDate;
  final DateTime endDate;
  final TournamentStatus status;
  final String description;
  final DateTime? registrationDeadline;
  final int? maxPlayers;
  final double? entryFee;
  final String type;
  final String category;
  final String rules;
  final String createdBy;

  Tournament({
    required this.id,
    required this.name,
    required this.location,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.createdBy,
    this.description = '',
    this.registrationDeadline,
    this.maxPlayers,
    this.entryFee,
    this.type = 'Open',
    this.category = 'Open',
    this.rules = '',
  });

  // ---------- COPY WITH ----------
  Tournament copyWith({
    String? id,
    String? name,
    String? location,
    DateTime? startDate,
    DateTime? endDate,
    TournamentStatus? status,
    String? description,
    DateTime? registrationDeadline,
    int? maxPlayers,
    double? entryFee,
    String? type,
    String? category,
    String? rules,
    String? createdBy,
  }) {
    return Tournament(
      id: id ?? this.id,
      name: name ?? this.name,
      location: location ?? this.location,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      status: status ?? this.status,
      description: description ?? this.description,
      registrationDeadline: registrationDeadline ?? this.registrationDeadline,
      maxPlayers: maxPlayers ?? this.maxPlayers,
      entryFee: entryFee ?? this.entryFee,
      type: type ?? this.type,
      category: category ?? this.category,
      rules: rules ?? this.rules,
      createdBy: createdBy ?? this.createdBy,
    );
  }

  // ---------- FROM FIRESTORE ----------
  factory Tournament.fromMap(Map<String, dynamic> map, String id) {
    return Tournament(
      id: id,
      name: map['name'] ?? '',
      location: map['location'] ?? '',
      startDate: (map['startDate'] as Timestamp).toDate(),
      endDate: (map['endDate'] as Timestamp).toDate(),

      status: TournamentStatus.values.firstWhere(
            (e) => e.name == (map['status'] ?? 'upcoming'),
        orElse: () => TournamentStatus.upcoming,
      ),

      description: map['description'] ?? '',
      registrationDeadline: map['registrationDeadline'] != null
          ? (map['registrationDeadline'] as Timestamp).toDate()
          : null,
      maxPlayers: map['maxPlayers'],
      entryFee: map['entryFee'] != null ? map['entryFee'].toDouble() : null,
      type: map['type'] ?? 'Open',
      category: map['category'] ?? 'Open',
      rules: map['rules'] ?? '',
      createdBy: map['createdBy'] ?? 'unknown',
    );
  }

  // ---------- TO FIRESTORE ----------
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'location': location,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'status': status.name,
      'description': description,
      'registrationDeadline':
      registrationDeadline != null ? Timestamp.fromDate(registrationDeadline!) : null,
      'maxPlayers': maxPlayers,
      'entryFee': entryFee,
      'type': type,
      'category': category,
      'rules': rules,
      'createdBy': createdBy,
    };
  }
}
