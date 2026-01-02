import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/match.dart';
import '../../utils/constants.dart';
import '../../auth_gate.dart';

class SpectatorDashboard extends StatefulWidget {
  const SpectatorDashboard({super.key});

  @override
  State<SpectatorDashboard> createState() => _SpectatorDashboardState();
}

class _SpectatorDashboardState extends State<SpectatorDashboard> {
  String _selectedFilter = "all";

  @override
  void initState() {
    super.initState();
    _ensureAnonymousLogin();
  }

  /// 🔐 Ensure spectator is logged in anonymously
  Future<void> _ensureAnonymousLogin() async {
    final auth = FirebaseAuth.instance;

    if (auth.currentUser == null) {
      await auth.signInAnonymously();
    }
  }

  /// 🚪 BACK TO LOGIN PAGE (Sign-out first!)
  Future<void> _goBackToLogin() async {
    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const AuthGate()),
          (route) => false,
    );
  }

  /// 🔎 Filter helpers
  List<Match> _filter(List<Match> list) {
    switch (_selectedFilter) {
      case "live":
        return list.where((m) => m.status == MatchStatus.inProgress).toList();
      case "upcoming":
        return list.where((m) => m.status == MatchStatus.scheduled).toList();
      case "completed":
        return list.where((m) => m.status == MatchStatus.completed).toList();
      default:
        return list;
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      /// 🔙 Handles phone/system back button
      onWillPop: () async {
        await _goBackToLogin();
        return false;
      },

      child: Scaffold(
        backgroundColor: Colors.grey[100],

        appBar: AppBar(
          backgroundColor: AppColors.primary,
          title: const Text("Spectator – Live Scores"),

          /// 🔙 AppBar back button
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _goBackToLogin,
          ),
        ),

        body: Column(
          children: [
            /// FILTER CHIPS
            Container(
              padding: const EdgeInsets.all(10),
              color: Colors.white,
              child: Row(
                children: [
                  _chip("All", "all"),
                  const SizedBox(width: 6),
                  _chip("Live", "live"),
                  const SizedBox(width: 6),
                  _chip("Upcoming", "upcoming"),
                  const SizedBox(width: 6),
                  _chip("Completed", "completed"),
                ],
              ),
            ),

            /// 🔴 MATCH LIST STREAM
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collectionGroup("matches")
                    .snapshots(),

                builder: (context, snap) {
                  if (snap.hasError) {
                    return Center(child: Text("Error: ${snap.error}"));
                  }

                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final matches = snap.data!.docs
                      .map((d) => Match.fromJson(d.data() as Map<String, dynamic>))
                      .toList();

                  final filtered = _filter(matches);

                  if (filtered.isEmpty) {
                    return const Center(child: Text("No matches to display"));
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(10),
                    itemCount: filtered.length,
                    itemBuilder: (context, i) => _matchCard(filtered[i]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// CHIP WIDGET
  Widget _chip(String label, String value) {
    return ChoiceChip(
      label: Text(label),
      selected: _selectedFilter == value,
      selectedColor: AppColors.primary.withOpacity(.2),
      onSelected: (_) => setState(() => _selectedFilter = value),
    );
  }

  /// MATCH CARD UI
  Widget _matchCard(Match m) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 10),

      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            /// HEADER
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Chip(
                  label: Text(m.status.displayName),
                  backgroundColor: m.status.color.withOpacity(.2),
                  labelStyle: TextStyle(color: m.status.color),
                ),
                Text(
                  "Court ${m.court}",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),

            const SizedBox(height: 10),

            /// TEAMS + SCORE
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(m.team1Name,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),

                Text(
                  m.scoreString,
                  style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary),
                ),

                Text(m.team2Name,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),

            const SizedBox(height: 8),

            /// TIME
            Row(
              children: [
                const Icon(Icons.access_time, size: 14),
                const SizedBox(width: 6),
                Text(
                    "${m.scheduledTime.hour.toString().padLeft(2, '0')}:${m.scheduledTime.minute.toString().padLeft(2, '0')}"),
              ],
            ),

            /// WINNER
            if (m.isCompleted && m.winnerName != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.emoji_events, color: Colors.amber),
                  const SizedBox(width: 6),
                  Text("Winner: ${m.winnerName!}"),
                ],
              ),
            ]
          ],
        ),
      ),
    );
  }
}
