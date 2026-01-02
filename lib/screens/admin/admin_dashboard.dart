import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../utils/constants.dart';
import 'user_management.dart';
import 'tournament_management.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  // 🔹 Stream for status count
  Stream<int> _countByStatus(String? status) {
    Query ref = FirebaseFirestore.instance.collection('tournaments');

    if (status != null) {
      ref = ref.where('status', isEqualTo: status);
    }

    return ref.snapshots().map((snap) => snap.docs.length);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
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
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 🔶 ADMIN CARD
            _buildAdminHeader(),

            const SizedBox(height: 20),

            // 📊 SYSTEM STATS
            const Text(
              "System Statistics",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: _StatusCountCard(
                    title: "Tournaments",
                    color: Colors.orange,
                    icon: Icons.flag,
                    stream: _countByStatus(null), // all tournaments
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatusCountCard(
                    title: "Upcoming",
                    color: Colors.blue,
                    icon: Icons.event,
                    stream: _countByStatus("upcoming"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatusCountCard(
                    title: "Ongoing",
                    color: Colors.green,
                    icon: Icons.play_arrow,
                    stream: _countByStatus("ongoing"),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // ⚡ QUICK ACTIONS
            const Text(
              "Quick Actions",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.2,
              children: [
                _QuickActionCard(
                  title: "User Management",
                  subtitle: "Manage all users",
                  icon: Icons.groups,
                  color: Colors.blue,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => UserManagement()),
                    );
                  },
                ),
                _QuickActionCard(
                  title: "Tournament Management",
                  subtitle: "Create & manage tournaments",
                  icon: Icons.emoji_events,
                  color: Colors.green,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => TournamentManagement()),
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

  // 🔶 HEADER CARD
  Widget _buildAdminHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8,
            offset: const Offset(0, 3),
          )
        ],
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.primary,
            child: Icon(Icons.admin_panel_settings, color: Colors.white),
          ),
          const SizedBox(width: 12),

          // Load admin Firestore profile
          Expanded(
            child: FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance
                  .collection("users")
                  .doc(FirebaseAuth.instance.currentUser!.uid)
                  .get(),
              builder: (context, snapshot) {
                String name = "Administrator";
                String email =
                    FirebaseAuth.instance.currentUser?.email ?? "";

                if (snapshot.hasData && snapshot.data!.exists) {
                  final data =
                  snapshot.data!.data() as Map<String, dynamic>?;
                  name = (data?["name"] ?? "Administrator").toString();
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Welcome, $name",
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    Text("System Administrator",
                        style: TextStyle(color: Colors.grey[700])),
                    Text(
                      "Email: $email",
                      style:
                      TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// 📊 STAT CARD WIDGET
class _StatusCountCard extends StatelessWidget {
  final String title;
  final Color color;
  final IconData icon;
  final Stream<int> stream;

  const _StatusCountCard({
    required this.title,
    required this.color,
    required this.icon,
    required this.stream,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: stream,
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;

        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color.withOpacity(.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color),
              const SizedBox(height: 6),
              Text(
                "$count",
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 22,
                ),
              ),
              Text(title),
            ],
          ),
        );
      },
    );
  }
}

/// ⚡ QUICK ACTION CARD
class _QuickActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 30),
              const SizedBox(height: 8),
              Text(title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 4),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10),
              )
            ],
          ),
        ),
      ),
    );
  }
}
