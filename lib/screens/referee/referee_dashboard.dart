import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/match.dart';
import '../../utils/constants.dart';

class RefereeDashboard extends StatefulWidget {
  const RefereeDashboard({super.key});

  @override
  State<RefereeDashboard> createState() => _RefereeDashboardState();
}

class _RefereeDashboardState extends State<RefereeDashboard> {
  final uid = FirebaseAuth.instance.currentUser!.uid;

  String selectedFilter = "inProgress"; // default = Live tab

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Referee Dashboard"),
        backgroundColor: AppColors.primary,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
            },
          ),
        ],
      ),

      body: Column(
        children: [
          _buildProfileCard(),
          const SizedBox(height: 10),
          _buildFilterChips(),
          Expanded(child: _buildMatchStream()),
        ],
      ),
    );
  }

  // ================= PROFILE CARD =================

  Widget _buildProfileCard() {
    final user = FirebaseAuth.instance.currentUser!;

    return Container(
      margin: const EdgeInsets.all(14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 3))
        ],
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: Colors.orange,
            child: Icon(Icons.sports_tennis, color: Colors.white),
          ),
          const SizedBox(width: 12),

          Expanded(
            child: Text(
              "Welcome, ${user.email}",
              style: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  // ================= FILTER CHIPS =================

  Widget _buildFilterChips() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _chip("Upcoming", "scheduled"),
        const SizedBox(width: 6),
        _chip("Live", "inProgress"),
        const SizedBox(width: 6),
        _chip("Completed", "completed"),
      ],
    );
  }

  Widget _chip(String text, String value) {
    return ChoiceChip(
      label: Text(text),
      selected: selectedFilter == value,
      selectedColor: AppColors.primary.withOpacity(.2),
      onSelected: (_) {
        setState(() => selectedFilter = value);
      },
    );
  }

  // ================= MATCH STREAM =================
  // client-side filtering avoids Firestore index problems

  Widget _buildMatchStream() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collectionGroup("matches")
          .snapshots(),

      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
            child: Text(
              "Error loading matches:\n${snap.error}",
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.red),
            ),
          );
        }

        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final matches = snap.data!.docs
            .map((d) => Match.fromJson(d.data() as Map<String, dynamic>))
            .where((m) => m.refereeId == uid)
            .where((m) => m.status.name == selectedFilter)
            .toList();

        if (matches.isEmpty) {
          return const Center(child: Text("No assigned matches"));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: matches.length,
          itemBuilder: (_, i) => _matchCard(matches[i]),
        );
      },
    );
  }

  // ================= MATCH CARD =================

  Widget _matchCard(Match m) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.only(bottom: 10),

      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status + court
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Chip(
                  label: Text(m.status.displayName),
                  backgroundColor: m.status.color.withOpacity(.2),
                  labelStyle: TextStyle(color: m.status.color),
                ),
                Text("Court ${m.court}"),
              ],
            ),

            const SizedBox(height: 8),

            // Team names + score
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(m.team1Name,
                    style:
                    const TextStyle(fontWeight: FontWeight.bold)),

                Text(
                  m.scoreString,
                  style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 26),
                ),

                Text(m.team2Name,
                    style:
                    const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),

            const SizedBox(height: 10),

            // ================= BUTTONS =================

            if (m.status == MatchStatus.scheduled)
              _actionButton(
                icon: Icons.play_arrow,
                color: Colors.green,
                text: "Start Match",
                onTap: () async {
                  await _updateMatch(m, {
                    "status": "inProgress",
                    "startedAt": FieldValue.serverTimestamp(),
                  });
                },
              ),

            if (m.status == MatchStatus.inProgress) ...[
              _scoreButtons(m),
              const SizedBox(height: 10),
              _actionButton(
                icon: Icons.flag,
                color: Colors.red,
                text: "End Match",
                onTap: () async => await _finishMatch(m),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // ================= SCORE CONTROLS =================

  Widget _scoreButtons(Match m) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _scoreAdjust("-", () => _changeScore(m, true, false)),
        _scoreAdjust("+", () => _changeScore(m, true, true)),
        _scoreAdjust("-", () => _changeScore(m, false, false)),
        _scoreAdjust("+", () => _changeScore(m, false, true)),
      ],
    );
  }

  Widget _scoreAdjust(String s, VoidCallback onTap) {
    return ElevatedButton(
      onPressed: onTap,
      child: Text(s, style: const TextStyle(fontSize: 18)),
    );
  }

  // ================= FIRESTORE ACTIONS =================

  Future<void> _changeScore(Match m, bool team1, bool inc) async {
    int s1 = m.team1Score;
    int s2 = m.team2Score;

    if (team1) {
      s1 += inc ? 1 : -1;
      if (s1 < 0) s1 = 0;
    } else {
      s2 += inc ? 1 : -1;
      if (s2 < 0) s2 = 0;
    }

    await _updateMatch(m, {
      "team1Score": s1,
      "team2Score": s2,
    });
  }

  Future<void> _finishMatch(Match m) async {
    final winner =
    m.team1Score > m.team2Score ? m.team1Id : m.team2Id;

    await _updateMatch(m, {
      "status": "completed",
      "winnerId": winner,
      "completedAt": FieldValue.serverTimestamp(),
    });
  }

  /// 🔥 FIXED: direct document update — no index required
  Future<void> _updateMatch(
      Match m, Map<String, dynamic> data) async {
    await FirebaseFirestore.instance
        .collection("tournaments")
        .doc(m.tournamentId)
        .collection("matches")
        .doc(m.id)
        .update(data);
  }

  // reusable button
  Widget _actionButton({
    required IconData icon,
    required String text,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        icon: Icon(icon),
        label: Text(text),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
        ),
        onPressed: onTap,
      ),
    );
  }
}
