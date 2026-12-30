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

  bool _authReady = false;

  // SIMULATED CR-03: one lookup per tournament, reused across cards
  final Map<String, Future<String>> _tournamentNames = {};

  Future<String> _tournamentName(String id) {
    if (id.isEmpty) return Future.value("Unknown tournament");
    return _tournamentNames.putIfAbsent(id, () async {
      final doc = await FirebaseFirestore.instance
          .collection("tournaments")
          .doc(id)
          .get();
      return (doc.data()?["name"] ?? "Unknown tournament").toString();
    });//fix this part

  }

  @override
  void initState() {
    super.initState();
    _ensureAnonymousLogin();
  }

  Future<void> _ensureAnonymousLogin() async {
    final auth = FirebaseAuth.instance;

    if (auth.currentUser == null) {
      await auth.signInAnonymously();
    }

    setState(() => _authReady = true);
  }
  Future<void> _goBackToLogin() async {
    await FirebaseAuth.instance.signOut();

    if (!mounted) return;

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const AuthGate()),
          (route) => false,
    );
  }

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
      onWillPop: () async {
        await _goBackToLogin();
        return false;
      },

      child: Scaffold(
        backgroundColor: Colors.grey[100],

        appBar: AppBar(
          backgroundColor: AppColors.primary,
          title: const Text("Spectator – Live Scores"),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _goBackToLogin,
          ),
        ),

        body: !_authReady
            ? const Center(child: CircularProgressIndicator())
            : StreamBuilder<User?>(
          stream: FirebaseAuth.instance.authStateChanges(),
          builder: (context, authSnap) {
            if (!authSnap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            return _buildContent();
          },
        ),
      ),
    );
  }


  Widget _buildContent() {
    return Column(
      children: [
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

        //Live Stream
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
    );
  }

  Widget _chip(String label, String value) {
    return ChoiceChip(
      label: Text(label),
      selected: _selectedFilter == value,
      selectedColor: AppColors.primary.withOpacity(.2),
      onSelected: (_) => setState(() => _selectedFilter = value),
    );
  }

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
            // SIMULATED CR-03: tournament name on match card
            FutureBuilder<String>(
              future: _tournamentName(m.tournamentId),
              builder: (context, snap) => Text(
                snap.hasError ? "Tournament unavailable" : snap.data ?? "Loading...",
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Chip(
                  label: Text(m.status.displayName),
                  backgroundColor: m.status.color.withOpacity(.2),
                  labelStyle: TextStyle(color: m.status.color),
                ),
                Text("Court ${m.court}",
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 10),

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
          ],
        ),
      ),
    );
  }
}
