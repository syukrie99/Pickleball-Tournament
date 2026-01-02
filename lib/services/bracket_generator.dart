import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/match.dart';

class Entrant {
  final String id;
  final String name;

  Entrant({
    required this.id,
    required this.name,
  });
}

class BracketGenerator {
  /// ------------------------------------------------------------
  /// 🔥 SINGLE ELIMINATION (with BYE auto-advance)
  /// ------------------------------------------------------------
  static List<Match> generateSingleElimination({
    required String tournamentId,
    required List<Entrant> entrants,
  }) {
    // random seed
    entrants.shuffle();

    // nearest power of 2
    int n = 1;
    while (n < entrants.length) {
      n *= 2;
    }

    // add BYE entries
    while (entrants.length < n) {
      entrants.add(Entrant(id: "BYE", name: "BYE"));
    }

    List<Match> matches = [];
    int court = 1;

    for (int i = 0; i < entrants.length; i += 2) {
      final e1 = entrants[i];
      final e2 = entrants[i + 1];

      // decide if BYE auto-wins
      String? autoWinner;
      MatchStatus status = MatchStatus.scheduled;

      if (e1.id == "BYE" && e2.id != "BYE") {
        autoWinner = e2.id;
        status = MatchStatus.completed;
      } else if (e2.id == "BYE" && e1.id != "BYE") {
        autoWinner = e1.id;
        status = MatchStatus.completed;
      }

      final matchId = FirebaseFirestore.instance
          .collection("tournaments")
          .doc(tournamentId)
          .collection("matches")
          .doc()
          .id;

      matches.add(
        Match(
          id: matchId,
          tournamentId: tournamentId,
          team1Id: e1.id,
          team2Id: e2.id,
          team1Name: e1.name,
          team2Name: e2.name,
          scheduledTime: DateTime.now().add(Duration(hours: i)),
          court: "Court $court",

          // pre-computed values instead of mutating finals
          status: status,
          winnerId: autoWinner,

          team1Score: 0,
          team2Score: 0,
          refereeId: null,
          duration: null,
          completedAt: null,

          // optional fields
          round: 1,
          matchNumber: court,
        ),
      );

      court++;
    }

    return matches;
  }

  /// ------------------------------------------------------------
  /// 🔁 ROUND ROBIN (fixed rotation algorithm)
  /// ------------------------------------------------------------
  static List<Match> generateRoundRobin({
    required String tournamentId,
    required List<Entrant> entrants,
  }) {
    List<Entrant> list = List.from(entrants);

    // add BYE if odd
    if (list.length.isOdd) {
      list.add(Entrant(id: "BYE", name: "BYE"));
    }

    final int n = list.length;
    final int rounds = n - 1;

    List<Match> matches = [];
    int matchIndex = 0;

    for (int round = 1; round <= rounds; round++) {
      for (int i = 0; i < n / 2; i++) {
        final p1 = list[i];
        final p2 = list[n - 1 - i];

        // skip BYE pairings
        if (p1.id == "BYE" || p2.id == "BYE") continue;

        final matchId = FirebaseFirestore.instance
            .collection("tournaments")
            .doc(tournamentId)
            .collection("matches")
            .doc()
            .id;

        matches.add(
          Match(
            id: matchId,
            tournamentId: tournamentId,
            team1Id: p1.id,
            team2Id: p2.id,
            team1Name: p1.name,
            team2Name: p2.name,
            scheduledTime:
            DateTime.now().add(Duration(hours: matchIndex)),
            court: "Court ${i + 1}",
            status: MatchStatus.scheduled,
            team1Score: 0,
            team2Score: 0,
            winnerId: null,
            refereeId: null,
            duration: null,
            completedAt: null,

            round: round,
            matchNumber: matchIndex + 1,
          ),
        );

        matchIndex++;
      }

      /// ✅ proper round-robin rotation
      ///
      /// fix first element
      /// rotate remaining players clockwise
      ///
      final first = list.first;
      final rest = list.sublist(1);

      // move last to front
      rest.insert(0, rest.removeLast());

      list = [first, ...rest];
    }

    return matches;
  }

  /// ------------------------------------------------------------
  /// ☁ SAVE MATCHES TO FIRESTORE (batched, safe)
  /// ------------------------------------------------------------
  static Future<void> saveMatchesToFirestore(
  String tournamentId,
  List<Match> matches,
) async {
final batch = FirebaseFirestore.instance.batch();

final collection = FirebaseFirestore.instance
    .collection("tournaments")
    .doc(tournamentId)
    .collection("matches");

for (final m in matches) {
final ref = collection.doc(m.id);
batch.set(ref, m.toJson());
}

await batch.commit();
}
}
