import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../utils/constants.dart';
import '../../models/match.dart';
import '../../services/bracket_generator.dart';

import 'bracket_view_screen.dart';

class MatchSchedulingScreen extends StatefulWidget {
  final String tournamentId;

  const MatchSchedulingScreen({
    super.key,
    required this.tournamentId,
  });

  @override
  State<MatchSchedulingScreen> createState() => _MatchSchedulingScreenState();
}

class _MatchSchedulingScreenState extends State<MatchSchedulingScreen> {
  bool loading = true;

  List<Entrant> entrants = [];
  String? tournamentName;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await _loadTournamentName();
    await _loadPlayers();
    setState(() => loading = false);
  }

  Future<void> _loadTournamentName() async {
    final doc = await FirebaseFirestore.instance
        .collection("tournaments")
        .doc(widget.tournamentId)
        .get();

    if (doc.exists) {
      tournamentName = doc['name'] ?? "Tournament";
    } else {
      tournamentName = "Tournament";
    }
  }

  Future<void> _loadPlayers() async {
    final snap = await FirebaseFirestore.instance
        .collection("tournaments")
        .doc(widget.tournamentId)
        .collection("players")
        .where("approved", isEqualTo: true)
        .get();

    entrants = snap.docs
        .map((d) => Entrant(
      id: d.id,
      name: d["name"] ?? "Player",
    ))
        .toList();
  }

  /// ---------------------------------------------------
  /// GENERATE BRACKET
  /// ---------------------------------------------------
  Future<void> _generate(String type) async {
    if (entrants.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Not enough players to schedule matches")),
      );
      return;
    }

    List<Match> matches = type == "KO"
        ? BracketGenerator.generateSingleElimination(
      tournamentId: widget.tournamentId,
      entrants: List.from(entrants),
    )
        : BracketGenerator.generateRoundRobin(
      tournamentId: widget.tournamentId,
      entrants: List.from(entrants),
    );

    await BracketGenerator.saveMatchesToFirestore(
      widget.tournamentId,
      matches,
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          type == "KO"
              ? "Knockout bracket generated successfully"
              : "Round-robin schedule generated successfully",
        ),
      ),
    );

    // auto open bracket after generate
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            BracketViewScreen(tournamentId: widget.tournamentId),
      ),
    );
  }

  /// ---------------------------------------------------
  /// OPEN BRACKET BUTTON
  /// ---------------------------------------------------
  Future<void> _openBracket() async {
    final snap = await FirebaseFirestore.instance
        .collection("tournaments")
        .doc(widget.tournamentId)
        .collection("matches")
        .limit(1)
        .get();

    if (snap.docs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("No bracket generated yet.")),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            BracketViewScreen(tournamentId: widget.tournamentId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Match Scheduling"),
        backgroundColor: AppColors.primary,
      ),

      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// HEADER CARD
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.primary,
                    child: Icon(Icons.sports_tennis,
                        color: Colors.white),
                  ),
                  const SizedBox(width: 14),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tournamentName ?? "Tournament",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Match Scheduling",
                          style: TextStyle(
                              color: Colors.grey[700], fontSize: 13),
                        ),
                        Text(
                          "Approved players: ${entrants.length}",
                          style: TextStyle(
                              color: Colors.grey[700], fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            const Text(
              "Generate Match Format",
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            /// ACTION BUTTONS
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 1.2,
              children: [
                _ActionCard(
                  color: Colors.green,
                  icon: Icons.account_tree,
                  title: "Knockout Bracket",
                  subtitle: "Single Elimination",
                  onTap: () => _generate("KO"),
                ),
                _ActionCard(
                  color: Colors.orange,
                  icon: Icons.grid_view,
                  title: "Round Robin",
                  subtitle: "Everyone vs Everyone",
                  onTap: () => _generate("RR"),
                ),
              ],
            ),

            const SizedBox(height: 22),

            /// 👇 NEW BUTTON ADDED HERE
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.remove_red_eye),
                label: const Text("View Generated Bracket"),
                onPressed: _openBracket,
              ),
            ),

            const SizedBox(height: 12),

            const Text(
              "Tip:",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const Text(
              "Knockout is best for large tournaments.\nRound robin is best for small groups.",
            ),
          ],
        ),
      ),
    );
  }
}

/// ===================================================
/// ACTION BUTTON CARD
/// ===================================================
class _ActionCard extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionCard({
    required this.color,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 36),
              const SizedBox(height: 6),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style:
                TextStyle(fontSize: 11, color: Colors.grey[700]),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
