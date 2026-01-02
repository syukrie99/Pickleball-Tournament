import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../utils/constants.dart';

class ApprovePlayersScreen extends StatefulWidget {
  final String tournamentId;

  const ApprovePlayersScreen({
    super.key,
    required this.tournamentId,
  });

  @override
  State<ApprovePlayersScreen> createState() => _ApprovePlayersScreenState();
}

class _ApprovePlayersScreenState extends State<ApprovePlayersScreen> {
  String? tournamentName;
  int? maxPlayers;

  @override
  void initState() {
    super.initState();
    _loadTournamentInfo();
  }

  Future<void> _loadTournamentInfo() async {
    final doc = await FirebaseFirestore.instance
        .collection("tournaments")
        .doc(widget.tournamentId)
        .get();

    if (doc.exists) {
      tournamentName = doc['name'] ?? "Tournament";
      maxPlayers = doc['maxPlayers'];
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Player Registrations"),
        backgroundColor: AppColors.primary,
      ),

      body: Column(
        children: [
          /// ---------- TOURNAMENT HEADER ----------
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(.05),
                    blurRadius: 8,
                    offset: const Offset(0, 4))
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tournamentName ?? "Loading...",
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 18),
                ),

                const SizedBox(height: 6),

                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection("tournaments")
                      .doc(widget.tournamentId)
                      .collection("players")
                      .where("approved", isEqualTo: true)
                      .snapshots(),
                  builder: (context, snap) {
                    final approved = snap.data?.docs.length ?? 0;
                    final max = maxPlayers;

                    return Text(
                      max == null
                          ? "Approved players: $approved"
                          : "Approved: $approved / $max   Remaining: ${max - approved}",
                      style: const TextStyle(fontSize: 13),
                    );
                  },
                ),
              ],
            ),
          ),

          /// ---------- PLAYER LIST ----------
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection("registrations")
                  .where("tournamentId", isEqualTo: widget.tournamentId)
                  .snapshots(),
              builder: (context, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snap.data!.docs.isEmpty) {
                  return const Center(child: Text("No registrations yet"));
                }

                final docs = snap.data!.docs;

                return ListView.builder(
                  padding: const EdgeInsets.all(10),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final reg = docs[i];
                    final data = reg.data() as Map<String, dynamic>;

                    final name = data["playerName"] ?? "Player";
                    final email = data["email"] ?? "-";
                    final category = data["category"] ?? "Open";
                    final status = (data["status"] ?? "pending").toString();

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.black.withOpacity(.05),
                              blurRadius: 8,
                              offset: const Offset(0, 4))
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          /// ---------- TOP ROW ----------
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: AppColors.primary,
                                child: Text(
                                  name.isNotEmpty ? name[0] : "?",
                                  style:
                                  const TextStyle(color: Colors.white),
                                ),
                              ),
                              const SizedBox(width: 10),

                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(name,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold)),
                                    Text(
                                      email,
                                      style: TextStyle(
                                          color: Colors.grey[700],
                                          fontSize: 12),
                                    ),
                                    Text(
                                      "Category: $category",
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),

                              _statusChip(status),
                            ],
                          ),

                          const SizedBox(height: 8),

                          /// ---------- APPROVE / REJECT BUTTON ROW ----------
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.check_circle,
                                    color: Colors.green),
                                tooltip: "Approve",
                                onPressed: () async {
                                  await reg.reference
                                      .update({"status": "approved"});

                                  /// also update players subcollection
                                  await FirebaseFirestore.instance
                                      .collection("tournaments")
                                      .doc(widget.tournamentId)
                                      .collection("players")
                                      .doc(data["userId"])
                                      .update({"approved": true});
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.cancel,
                                    color: Colors.red),
                                tooltip: "Reject",
                                onPressed: () async {
                                  await reg.reference
                                      .update({"status": "rejected"});

                                  await FirebaseFirestore.instance
                                      .collection("tournaments")
                                      .doc(widget.tournamentId)
                                      .collection("players")
                                      .doc(data["userId"])
                                      .update({"approved": false});
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// ---------- STATUS CHIP ----------
  Widget _statusChip(String status) {
    Color color;

    switch (status) {
      case "approved":
        color = Colors.green;
        break;
      case "rejected":
        color = Colors.red;
        break;
      default:
        color = Colors.orange;
    }

    return Chip(
      label: Text(
        status.toUpperCase(),
        style: const TextStyle(color: Colors.white, fontSize: 10),
      ),
      backgroundColor: color,
    );
  }
}
