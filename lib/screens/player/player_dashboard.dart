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

    final service = Provider.of<TournamentService>(context);

    final upcoming =
    service.getTournamentsByStatus(TournamentStatus.upcoming);

    final ongoing =
    service.getTournamentsByStatus(TournamentStatus.ongoing);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Player Dashboard"),
        backgroundColor: AppColors.primary,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async => await FirebaseAuth.instance.signOut(),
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
            _playerStatusCard(user.uid),

            const SizedBox(height: 16),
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
            ],

            const SizedBox(height: 20),
            _sectionHeader("Available", Colors.blue, upcoming.length),
            const SizedBox(height: 8),

            service.isLoading
                ? const Center(child: CircularProgressIndicator())
                : Column(
              children: upcoming
                  .map((t) => TournamentCard(
                tournament: t,
                onTap: () => _openView(context, t),
              ))
                  .toList(),
            )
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

  Widget _playerHeader(String uid) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection("users").doc(uid).get(),
      builder: (context, snap) {
        final name =
        snap.hasData ? (snap.data!["name"] ?? "Player").toString() : "Player";

        return Container(
          padding: const EdgeInsets.all(12),
          decoration: _cardBox(),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: AppColors.primary,
                child: Icon(Icons.person, color: Colors.white),
              ),
              const SizedBox(width: 10),

              Expanded(
                child: Text(
                  "Welcome, $name",
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              Chip(
                label: const Text(
                  "ACTIVE",
                  style: TextStyle(color: Colors.white, fontSize: 10),
                ),
                backgroundColor: Colors.green,
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _playerStatusCard(String uid) {
    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection("users").doc(uid).get(),
      builder: (context, u) {
        if (!u.hasData) {
          return const Text("Loading status...");
        }

        final playerName = (u.data!["name"] ?? "").toString();

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: _cardBox(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Your Status",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 5),

              /// LAST MATCH
              _lastMatchWidget(playerName),

              /// NEXT OPPONENT
              _nextOpponentWidget(playerName),
            ],
          ),
        );
      },
    );
  }

  Widget _lastMatchWidget(String playerName) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collectionGroup("matches")
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Text("Last Match: loading...");
        }

        final list = snap.data!.docs
            .map((d) => d.data() as Map<String, dynamic>)
            .where((m) =>
        m["team1Name"] == playerName ||
            m["team2Name"] == playerName)
            .toList();

        if (list.isEmpty) {
          return const Text("Last Match: none yet");
        }

        list.sort((a, b) {
          final at = (a["completedAt"] ?? a["scheduledTime"]) as Timestamp;
          final bt = (b["completedAt"] ?? b["scheduledTime"]) as Timestamp;
          return bt.compareTo(at);
        });

        final m = list.first;

        final bool youWon =
            m["winnerId"] != null &&
                ((m["winnerId"] == m["team1Id"] &&
                    m["team1Name"] == playerName) ||
                    (m["winnerId"] == m["team2Id"] &&
                        m["team2Name"] == playerName));

        final opponent = m["team1Name"] == playerName
            ? m["team2Name"]
            : m["team1Name"];

        return Text(
          "Last Match: ${youWon ? "WIN" : "LOSE"} vs $opponent  (${m["team1Score"]}-${m["team2Score"]})",
          style: TextStyle(
              color: youWon ? Colors.green : Colors.red,
              fontWeight: FontWeight.bold),
        );
      },
    );
  }

  Widget _nextOpponentWidget(String playerName) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collectionGroup("matches")
          .where("status", isEqualTo: "scheduled")
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Text("Next Opponent: loading...");
        }

        for (final d in snap.data!.docs) {
          final m = d.data() as Map<String, dynamic>;

          if (m["team1Name"] == playerName) {
            return Text("Next Opponent: ${m["team2Name"]}");
          }
          if (m["team2Name"] == playerName) {
            return Text("Next Opponent: ${m["team1Name"]}");
          }
        }

        return const Text("Next Opponent: none scheduled");
      },
    );
  }
  BoxDecoration _cardBox() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      boxShadow: [
        BoxShadow(
            color: Colors.black.withOpacity(.05),
            blurRadius: 8,
            offset: const Offset(0, 4))
      ],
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

Widget _sectionHeader(String title, Color color, int count) {
  return Row(
    children: [
      Text(title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      const SizedBox(width: 6),
      Chip(
        label: Text(count.toString(),
            style: const TextStyle(color: Colors.white, fontSize: 10)),
        backgroundColor: color,
      )
    ],
  );
}
