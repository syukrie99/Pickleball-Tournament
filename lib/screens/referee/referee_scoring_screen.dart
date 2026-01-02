import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RefereeScoringScreen extends StatefulWidget {
  final String tournamentId;
  final String matchId;

  const RefereeScoringScreen({
    super.key,
    required this.tournamentId,
    required this.matchId,
  });

  @override
  State<RefereeScoringScreen> createState() => _RefereeScoringScreenState();
}

class _RefereeScoringScreenState extends State<RefereeScoringScreen> {
  @override
  Widget build(BuildContext context) {
    final doc = FirebaseFirestore.instance
        .collection("tournaments")
        .doc(widget.tournamentId)
        .collection("matches")
        .doc(widget.matchId);

    return Scaffold(
      appBar: AppBar(title: const Text("Score Match")),

      body: StreamBuilder<DocumentSnapshot>(
        stream: doc.snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());

          final data = snap.data!.data() as Map<String, dynamic>;

          int s1 = data["team1Score"] ?? 0;
          int s2 = data["team2Score"] ?? 0;

          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text("${data['team1Name']} vs ${data['team2Name']}"),

              const SizedBox(height: 20),

              Text("Score: $s1 - $s2", style: const TextStyle(fontSize: 32)),

              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton(
                    child: const Text("+ Team 1"),
                    onPressed: () => doc.update({"team1Score": s1 + 1}),
                  ),
                  ElevatedButton(
                    child: const Text("+ Team 2"),
                    onPressed: () => doc.update({"team2Score": s2 + 1}),
                  ),
                ],
              ),

              const SizedBox(height: 20),

              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                child: const Text("Finish Match"),
                onPressed: () async {
                  await doc.update({
                    "status": "completed",
                    "winnerId": s1 > s2 ? data["team1Id"] : data["team2Id"],
                    "completedAt": DateTime.now(),
                  });

                  Navigator.pop(context);
                },
              )
            ],
          );
        },
      ),
    );
  }
}
