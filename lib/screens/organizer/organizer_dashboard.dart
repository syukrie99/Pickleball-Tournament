import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../utils/constants.dart';
import '../admin/tournament_management.dart';
import 'registration_approval_screen.dart';
import 'match_scheduling_screen.dart';
import 'assign_referee_screen.dart';

class OrganizerDashboard extends StatelessWidget {
  const OrganizerDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Organizer Dashboard'),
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

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            /// ======================================================
            /// PROFILE CARD
            /// ======================================================
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  )
                ],
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.primary,
                    child: Icon(Icons.event_available, color: Colors.white),
                  ),
                  const SizedBox(width: 12),

                  Expanded(
                    child: FutureBuilder<DocumentSnapshot>(
                      future: FirebaseFirestore.instance
                          .collection("users")
                          .doc(uid)
                          .get(),
                      builder: (context, snap) {
                        String name = "Organizer";
                        final email =
                            FirebaseAuth.instance.currentUser?.email ?? "";

                        if (snap.hasData && snap.data!.exists) {
                          name =
                              (snap.data!.get("name") ?? "Organizer").toString();
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Welcome, $name",
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Text("Tournament Organizer"),
                            Text(
                              email,
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            /// ======================================================
            /// STATISTICS TITLE
            /// ======================================================
            const Text(
              "My Tournament Statistics",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            /// ======================================================
            /// LIVE STATS
            /// ======================================================
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection("tournaments")
                  .where("createdBy", isEqualTo: uid)
                  .snapshots(),
              builder: (context, snapshot) {
                int total = 0;
                int upcoming = 0;
                int ongoing = 0;
                int completed = 0;

                if (snapshot.hasData) {
                  total = snapshot.data!.docs.length;

                  for (var doc in snapshot.data!.docs) {
                    final data = doc.data() as Map<String, dynamic>;
                    final status = (data["status"] ?? "upcoming").toString();

                    if (status == "upcoming") upcoming++;
                    if (status == "ongoing") ongoing++;
                    if (status == "completed") completed++;
                  }
                }

                return Row(
                  children: [
                    _StatCard(
                      title: "Total",
                      value: total.toString(),
                      icon: Icons.flag,
                      color: Colors.blue,
                    ),
                    const SizedBox(width: 10),
                    _StatCard(
                      title: "Upcoming",
                      value: upcoming.toString(),
                      icon: Icons.calendar_today,
                      color: Colors.orange,
                    ),
                    const SizedBox(width: 10),
                    _StatCard(
                      title: "Ongoing",
                      value: ongoing.toString(),
                      icon: Icons.play_circle_fill,
                      color: Colors.green,
                    ),
                    const SizedBox(width: 10),
                    _StatCard(
                      title: "Completed",
                      value: completed.toString(),
                      icon: Icons.check_circle,
                      color: Colors.purple,
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 20),

            /// ======================================================
            /// MANAGEMENT HEADER
            /// ======================================================
            const Text(
              "Tournament Management",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            /// ======================================================
            /// MANAGEMENT SHORTCUT CARDS
            /// ======================================================
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.15,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              children: [
                _ManagementCard(
                  title: "Create Tournament",
                  subtitle: "Add new tournament",
                  icon: Icons.add_circle,
                  color: Colors.green,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => TournamentManagement()),
                    );
                  },
                ),

                _ManagementCard(
                  title: "Approve Players",
                  subtitle: "Pending registrations",
                  icon: Icons.people,
                  color: Colors.purple,
                  onTap: () async {
                    final snap = await FirebaseFirestore.instance
                        .collection("tournaments")
                        .where("createdBy", isEqualTo: uid)
                        .limit(1)
                        .get();

                    if (snap.docs.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content:
                            Text("You have not created tournaments yet")),
                      );
                      return;
                    }

                    final tid = snap.docs.first.id;

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            ApprovePlayersScreen(tournamentId: tid),
                      ),
                    );
                  },
                ),

                _ManagementCard(
                  title: "Match Scheduling",
                  subtitle: "Generate brackets",
                  icon: Icons.sports_tennis,
                  color: Colors.orange,
                  onTap: () async {
                    final snap = await FirebaseFirestore.instance
                        .collection("tournaments")
                        .where("createdBy", isEqualTo: uid)
                        .limit(1)
                        .get();

                    if (snap.docs.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text("Create a tournament first")),
                      );
                      return;
                    }

                    final tid = snap.docs.first.id;

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            MatchSchedulingScreen(tournamentId: tid),
                      ),
                    );
                  },
                ),

                _ManagementCard(
                  title: "Assign Referees",
                  subtitle: "Match referee assignment",
                  icon: Icons.assignment_ind,
                  color: Colors.red,
                  onTap: () async {
                    final snap = await FirebaseFirestore.instance
                        .collection("tournaments")
                        .where("createdBy", isEqualTo: uid)
                        .limit(1)
                        .get();

                    if (snap.docs.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text("Create a tournament first")),
                      );
                      return;
                    }

                    final tid = snap.docs.first.id;

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            AssignRefereeScreen(tournamentId: tid),
                      ),
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// =================================================================
/// FIXED — SAME SIZE STAT CARD
/// =================================================================
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final Color color;
  final IconData icon;

  const _StatCard({
    required this.title,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: SizedBox(
        height: 100, // 🔥 uniform height
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color),
              Text(
                value,
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 22, color: color),
              ),
              Text(
                title,
                softWrap: false,
                overflow: TextOverflow.ellipsis, // 🔥 prevents wrapping
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// =================================================================
/// MANAGEMENT TILE
/// =================================================================
class _ManagementCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ManagementCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 34),
              const SizedBox(height: 6),
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 2),
              Text(subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: Colors.grey[600])),
            ],
          ),
        ),
      ),
    );
  }
}
