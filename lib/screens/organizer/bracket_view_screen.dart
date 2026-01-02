import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/match.dart';
import '../../utils/constants.dart';

class BracketViewScreen extends StatelessWidget {
  final String tournamentId;

  const BracketViewScreen({
    super.key,
    required this.tournamentId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],

      appBar: AppBar(
        backgroundColor: AppColors.primary,
        title: const Text("Tournament Bracket"),
      ),

      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection("tournaments")
            .doc(tournamentId)
            .collection("matches")
            .orderBy("round")
            .snapshots(),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final all = snap.data!.docs
              .map((d) => Match.fromJson(d.data() as Map<String, dynamic>))
              .toList();

          if (all.isEmpty) {
            return const Center(child: Text("Bracket not generated yet"));
          }

          // group by round
          final Map<int, List<Match>> rounds = {};
          for (final m in all) {
            final r = m.round ?? 1;
            rounds.putIfAbsent(r, () => []);
            rounds[r]!.add(m);
          }

          final sortedRounds = rounds.keys.toList()..sort();

          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: sortedRounds.map((round) {
                  final matches = rounds[round]!;

                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          "Round $round",
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16),
                        ),

                        const SizedBox(height: 10),

                        ...matches.map((m) => _matchCard(m)).toList(),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          );
        },
      ),
    );
  }

  /// MATCH CARD
  Widget _matchCard(Match m) {
    final bool hasWinner = m.isCompleted && m.winnerId != null;
    final bool team1Win = hasWinner && m.winnerId == m.team1Id;
    final bool team2Win = hasWinner && m.winnerId == m.team2Id;

    return Container(
      width: 200, // slightly wider to avoid overflow
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: hasWinner
            ? Border.all(color: Colors.amber, width: 2)
            : Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: hasWinner
                ? Colors.amber.withOpacity(.35)
                : Colors.black.withOpacity(.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          )
        ],
      ),

      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          /// TEAM 1
          Text(
            m.team1Name,
            textAlign: TextAlign.center,
            softWrap: true,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: team1Win ? Colors.amber[800] : Colors.black87,
            ),
          ),

          /// TEAM 2
          Text(
            m.team2Name,
            textAlign: TextAlign.center,
            softWrap: true,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: team2Win ? Colors.amber[800] : Colors.black87,
            ),
          ),

          const SizedBox(height: 6),

          /// SCORE
          Text(
            "${m.team1Score}  -  ${m.team2Score}",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: hasWinner ? Colors.amber[800] : AppColors.primary,
            ),
          ),

          /// WINNER LABEL (overflow safe)
          if (hasWinner) ...[
            const SizedBox(height: 6),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.emoji_events,
                    color: Colors.amber, size: 18),

                const SizedBox(width: 4),

                Flexible(
                  child: Text(
                    "Winner: ${m.winnerName!}",
                    textAlign: TextAlign.center,
                    softWrap: true,
                    overflow: TextOverflow.visible,
                    style: TextStyle(
                      color: Colors.amber[800],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
