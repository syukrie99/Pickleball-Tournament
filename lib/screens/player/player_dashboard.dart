import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../services/tournament_service.dart';
import '../../models/tournament.dart';
import '../../utils/constants.dart';
import '../../widgets/tournament_card.dart';

import 'tournament_view.dart';
import 'chatbot_screen.dart';

class PlayerDashboard extends StatelessWidget {
  const PlayerDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final tournamentService = Provider.of<TournamentService>(context);

    final upcoming =
    tournamentService.getTournamentsByStatus(TournamentStatus.upcoming);

    final ongoing =
    tournamentService.getTournamentsByStatus(TournamentStatus.ongoing);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Player Dashboard"),
        backgroundColor: AppColors.primary,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
          )
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _playerHeader(user.uid),

            const SizedBox(height: 12),

            /// PLAYER STATUS BOX
            _playerStatusCard(user.uid),

            const SizedBox(height: 16),

            /// ONGOING
            if (ongoing.isNotEmpty) ...[
              _sectionHeader("Ongoing", Colors.green, ongoing.length),
              const SizedBox(height: 8),

              SizedBox(
                height: 260,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: ongoing.length,
                  itemBuilder: (context, i) {
                    final t = ongoing[i];
                    return SizedBox(
                      width: 260,
                      child: TournamentCard(
                        tournament: t,
                        onTap: () => _openView(context, t),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 16),
            ],

            /// AVAILABLE
            _sectionHeader("Available", Colors.blue, upcoming.length),
            const SizedBox(height: 8),

            tournamentService.isLoading
                ? const Center(child: CircularProgressIndicator())
                : Column(
              children: upcoming
                  .map(
                    (t) => TournamentCard(
                  tournament: t,
                  onTap: () => _openView(context, t),
                ),
              )
                  .toList(),
            ),
          ],
        ),
      ),

      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.smart_toy),
        label: const Text("Ask AI"),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ChatbotScreen()),
          );
        },
      ),
    );
  }

  /// ----------------------------------------------------------
  /// HEADER WITH NAME
  /// ----------------------------------------------------------
  Widget _playerHeader(String uid) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(.05),
              blurRadius: 8,
              offset: const Offset(0, 4))
        ],
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: AppColors.primary,
            child: Icon(Icons.person, color: Colors.white),
          ),
          const SizedBox(width: 10),

          Expanded(
            child: FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance
                  .collection("users")
                  .doc(uid)
                  .get(),
              builder: (context, s) {
                final name = s.hasData
                    ? (s.data!.get("name") ?? "Player").toString()
                    : "Player";

                return Text(
                  "Welcome, $name",
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                );
              },
            ),
          ),

          Chip(
            label: const Text(
              "ACTIVE",
              style: TextStyle(color: Colors.white, fontSize: 10),
            ),
            backgroundColor: Colors.green,
          )
        ],
      ),
    );
  }

  /// ----------------------------------------------------------
  /// PLAYER STATUS CARD (LAST MATCH + NEXT OPPONENT)
  /// ----------------------------------------------------------
  Widget _playerStatusCard(String uid) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(.05),
              blurRadius: 8,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Your Status",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 6),

          /// LAST MATCH
          _lastMatchWidget(uid),

          /// NEXT OPPONENT
          _nextOpponentWidget(uid),
        ],
      ),
    );
  }

  /// ----------------------------------------------------------
  /// Helper: Map Auth UID → Tournament Player Document ID
  /// ----------------------------------------------------------
  Future<String?> _getTournamentPlayerId(
      String uid, String tournamentId) async {
    final snap = await FirebaseFirestore.instance
        .collection("tournaments")
        .doc(tournamentId)
        .collection("players")
        .where("userId", isEqualTo: uid)
        .limit(1)
        .get();

    if (snap.docs.isEmpty) return null;
    return snap.docs.first.id;
  }

  /// ----------------------------------------------------------
  /// LAST MATCH RESULT
  /// ----------------------------------------------------------
  Widget _lastMatchWidget(String uid) {
    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance.collection("tournaments").get(),
      builder: (context, tSnap) {
        if (!tSnap.hasData) {
          return const Text("Last Match: loading...");
        }

        final tournaments = tSnap.data!.docs;

        return FutureBuilder<List<String?>>(
          future: Future.wait(
            tournaments.map((t) => _getTournamentPlayerId(uid, t.id)),
          ),
          builder: (context, playerIdsSnap) {
            if (!playerIdsSnap.hasData) {
              return const Text("Last Match: loading...");
            }

            final ids = playerIdsSnap.data!.whereType<String>().toList();

            return StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collectionGroup("matches")
                  .snapshots(),
              builder: (context, mSnap) {
                if (!mSnap.hasData) {
                  return const Text("Last Match: loading...");
                }

                final docs = mSnap.data!.docs;

                final myMatches = docs.where((d) {
                  final m = d.data() as Map<String, dynamic>;
                  return ids.contains(m["team1Id"]) ||
                      ids.contains(m["team2Id"]);
                }).toList();

                if (myMatches.isEmpty) {
                  return const Text("Last Match: none yet");
                }

                myMatches.sort((a, b) {
                  final at = a["completedAt"] ?? Timestamp.now();
                  final bt = b["completedAt"] ?? Timestamp.now();
                  return (bt as Timestamp).compareTo(at as Timestamp);
                });

                final m = myMatches.first.data() as Map<String, dynamic>;
                final myId = ids.firstWhere(
                        (id) => id == m["team1Id"] || id == m["team2Id"]);

                final youWon = m["winnerId"] == myId;

                final opp = m["team1Id"] == myId
                    ? m["team2Name"]
                    : m["team1Name"];

                return Text(
                  "Last Match: ${youWon ? "WIN" : "LOSE"} vs $opp (${m["team1Score"]}-${m["team2Score"]})",
                  style: TextStyle(
                      color: youWon ? Colors.green : Colors.red,
                      fontWeight: FontWeight.bold),
                );
              },
            );
          },
        );
      },
    );
  }

  /// ----------------------------------------------------------
  /// NEXT OPPONENT
  /// ----------------------------------------------------------
  Widget _nextOpponentWidget(String uid) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collectionGroup("matches")
          .where("status", isEqualTo: "scheduled")
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Text("Next Opponent: loading...");
        }

        final matches = snap.data!.docs;

        for (final d in matches) {
          final m = d.data() as Map<String, dynamic>;

          if (m["team1UserId"] == uid) {
            return Text("Next Opponent: ${m["team2Name"]}");
          }
          if (m["team2UserId"] == uid) {
            return Text("Next Opponent: ${m["team1Name"]}");
          }
        }

        return const Text("Next Opponent: none scheduled");
      },
    );
  }

  void _openView(BuildContext context, Tournament t) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TournamentView(tournament: t),
      ),
    );
  }
}

/// SECTION HEADER UI REUSED
Widget _sectionHeader(String title, Color color, int count) {
  return Row(
    children: [
      Text(title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
      const SizedBox(width: 6),
      Chip(
        label: Text(
          count.toString(),
          style: const TextStyle(color: Colors.white, fontSize: 10),
        ),
        backgroundColor: color,
      ),
    ],
  );
}
