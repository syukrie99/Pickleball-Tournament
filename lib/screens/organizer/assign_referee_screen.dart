import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../utils/constants.dart';

class AssignRefereeScreen extends StatelessWidget {
  final String tournamentId;

  const AssignRefereeScreen({
    super.key,
    required this.tournamentId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],

      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text("Assign Referees"),
      ),

      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("tournaments")
            .doc(tournamentId)
            .collection("matches")
            .orderBy("round") // <-- sort by round ascending
            .snapshots(),

        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snap.data!.docs;

          if (docs.isEmpty) {
            return const Center(child: Text("No matches created yet"));
          }

          /// group matches by round
          final Map<int, List<QueryDocumentSnapshot>> rounds = {};
          for (final d in docs) {
            final data = d.data() as Map<String, dynamic>;
            final r = (data["round"] ?? 1) as int;
            rounds.putIfAbsent(r, () => []);
            rounds[r]!.add(d);
          }

          final sortedRounds = rounds.keys.toList()..sort();

          return ListView(
            padding: const EdgeInsets.all(12),
            children: sortedRounds.map((round) {
              final matches = rounds[round]!;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 6),

                  /// ROUND HEADER
                  Row(
                    children: [
                      Text(
                        "Round $round",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Chip(
                        label: Text(matches.length.toString()),
                        backgroundColor: AppColors.primary,
                        labelStyle: const TextStyle(color: Colors.white),
                      )
                    ],
                  ),

                  const SizedBox(height: 8),

                  ...matches.map((matchDoc) {
                    final data = matchDoc.data() as Map<String, dynamic>;

                    final team1 = data["team1Name"] ?? "Team 1";
                    final team2 = data["team2Name"] ?? "Team 2";
                    final court = data["court"] ?? "TBA";

                    final refereeName =
                    (data["refereeName"] ?? "Unassigned").toString();

                    return Card(
                      elevation: 3,
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)
                      ),

                      child: ListTile(
                        title: Text(
                          "$team1  vs  $team2",
                          style: const TextStyle(
                              fontWeight: FontWeight.bold),
                        ),

                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),

                            Text("Court: $court"),

                            const SizedBox(height: 2),

                            Row(
                              children: [
                                const Icon(Icons.sports, size: 14),
                                const SizedBox(width: 4),

                                Text(
                                  refereeName,
                                  style: TextStyle(
                                    color: refereeName == "Unassigned"
                                        ? Colors.red
                                        : Colors.green[700],
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),

                        trailing: const Icon(Icons.edit, color: Colors.orange),

                        onTap: () => _openRefereePicker(
                          context,
                          matchDoc.id,
                          refereeName,
                        ),
                      ),
                    );
                  }).toList(),

                  const SizedBox(height: 16),
                ],
              );
            }).toList(),
          );
        },
      ),
    );
  }

  /// REFEREE PICKER UI
  void _openRefereePicker(
      BuildContext context,
      String matchId,
      String currentReferee,
      ) async {

    final snap = await FirebaseFirestore.instance.collection("users").get();

    final referees = snap.docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>;
      final role = (data["role"] ?? "").toString().toLowerCase();
      return role == "referee";
    }).toList();

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))
      ),

      builder: (_) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),

              Container(
                height: 4,
                width: 55,
                decoration: BoxDecoration(
                  color: Colors.grey[400],
                  borderRadius: BorderRadius.circular(20),
                ),
              ),

              const SizedBox(height: 14),

              const Text(
                "Select Referee",
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18
                ),
              ),

              const Divider(),

              if (referees.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text("No referees found."),
                )
              else
                ...referees.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final name =
                  (data["name"] ?? doc["email"] ?? "Referee").toString();

                  return ListTile(
                    title: Text(name),
                    trailing: currentReferee == name
                        ? const Icon(Icons.check, color: Colors.green)
                        : null,
                    onTap: () async {
                      await FirebaseFirestore.instance
                          .collection("tournaments")
                          .doc(tournamentId)
                          .collection("matches")
                          .doc(matchId)
                          .update({
                        "refereeName": name,
                        "refereeId": doc.id,
                      });

                      Navigator.pop(context);
                    },
                  );
                }).toList(),
            ],
          ),
        );
      },
    );
  }
}
