import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/tournament.dart';
import '../../services/tournament_service.dart';

class TournamentManagement extends StatefulWidget {
  @override
  State<TournamentManagement> createState() => _TournamentManagementState();
}

class _TournamentManagementState extends State<TournamentManagement> {
  TournamentStatus _selectedFilter = TournamentStatus.upcoming;

  @override
  Widget build(BuildContext context) {
    final service = Provider.of<TournamentService>(context);
    final tournaments = service.getTournamentsByStatus(_selectedFilter);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tournament Management'),
        backgroundColor: Colors.orange,
        elevation: 2,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(context),
        label: const Text('Add Tournament'),
        icon: const Icon(Icons.add),
        backgroundColor: Colors.orange,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Wrap(
              spacing: 8,
              children: TournamentStatus.values.map((status) {
                return ChoiceChip(
                  label: Text(status.name.toUpperCase()),
                  selectedColor: Colors.orange.shade200,
                  selected: _selectedFilter == status,
                  onSelected: (_) {
                    setState(() => _selectedFilter = status);
                  },
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 8),

          Expanded(
            child: service.isLoading
                ? const Center(child: CircularProgressIndicator())
                : tournaments.isEmpty
                ? const _EmptyState()
                : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: tournaments.length,
              itemBuilder: (context, i) {
                final t = tournaments[i];
                return _TournamentCard(
                  t: t,
                  onEdit: () => _openForm(context, tournament: t),
                  onDelete: () => _delete(context, t.id),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _fmt(DateTime d) => '${d.day}/${d.month}/${d.year}';

  // ---------------- CREATE / EDIT FORM ----------------
  void _openForm(BuildContext context, {Tournament? tournament}) {
    final name = TextEditingController(text: tournament?.name ?? '');
    final location = TextEditingController(text: tournament?.location ?? '');
    final description =
    TextEditingController(text: tournament?.description ?? '');
    final rules = TextEditingController(text: tournament?.rules ?? '');

    DateTime start = tournament?.startDate ?? DateTime.now();
    DateTime end =
        tournament?.endDate ?? DateTime.now().add(const Duration(days: 1));
    DateTime? regDeadline = tournament?.registrationDeadline;

    TournamentStatus status =
        tournament?.status ?? TournamentStatus.upcoming;

    String type = tournament?.type ?? "Open";
    String category = tournament?.category ?? "Open";

    int? maxPlayers = tournament?.maxPlayers;
    double? entryFee = tournament?.entryFee;

    final uid = FirebaseAuth.instance.currentUser!.uid;

    showModalBottomSheet(
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      context: context,
      builder: (_) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return DraggableScrollableSheet(
              initialChildSize: 0.9,
              maxChildSize: 0.97,
              minChildSize: 0.6,
              builder: (_, controller) {
                return Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                    boxShadow: [
                      BoxShadow(
                        blurRadius: 12,
                        color: Colors.black.withOpacity(0.1),
                      )
                    ],
                  ),
                  padding: const EdgeInsets.all(16),
                  child: SingleChildScrollView(
                    controller: controller,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 60,
                            height: 6,
                            decoration: BoxDecoration(
                              color: Colors.grey[400],
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        Text(
                          tournament == null
                              ? 'Create Tournament'
                              : 'Edit Tournament',
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold),
                        ),

                        const SizedBox(height: 16),

                        const Text(
                          "Basic Information",
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),

                        _inputCard(
                          child: TextField(
                            controller: name,
                            decoration: const InputDecoration(
                              icon: Icon(Icons.emoji_events),
                              labelText: 'Tournament Name',
                              border: InputBorder.none,
                            ),
                          ),
                        ),

                        _inputCard(
                          child: TextField(
                            controller: location,
                            decoration: const InputDecoration(
                              icon: Icon(Icons.place),
                              labelText: 'Location',
                              border: InputBorder.none,
                            ),
                          ),
                        ),

                        _inputCard(
                          child: TextField(
                            controller: description,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              icon: Icon(Icons.description),
                              labelText: 'Description',
                              border: InputBorder.none,
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        const Text(
                          "Dates",
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),

                        _dateTile(
                          text: "Start Date: ${_fmt(start)}",
                          icon: Icons.calendar_today,
                          onTap: () async {
                            final pick = await showDatePicker(
                              context: context,
                              initialDate: start,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2100),
                            );

                            if (pick != null) {
                              setModalState(() {
                                start = pick;
                                if (end.isBefore(start)) {
                                  end =
                                      start.add(const Duration(days: 1));
                                }
                              });
                            }
                          },
                        ),

                        _dateTile(
                          text: "End Date: ${_fmt(end)}",
                          icon: Icons.event,
                          onTap: () async {
                            final pick = await showDatePicker(
                              context: context,
                              initialDate: end,
                              firstDate: start,
                              lastDate: DateTime(2100),
                            );

                            if (pick != null) {
                              setModalState(() {
                                end = pick;
                              });
                            }
                          },
                        ),

                        _dateTile(
                          text:
                          "Registration Deadline: ${regDeadline != null ? _fmt(regDeadline!) : "Not set"}",
                          icon: Icons.timer,
                          onTap: () async {
                            final pick = await showDatePicker(
                              context: context,
                              initialDate: regDeadline ?? DateTime.now(),
                              firstDate: DateTime(2020),
                              lastDate: end,
                            );

                            if (pick != null) {
                              setModalState(() {
                                regDeadline = pick;
                              });
                            }
                          },
                        ),

                        const SizedBox(height: 12),

                        const Text(
                          "Tournament Settings",
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),

                        _inputCard(
                          child: DropdownButtonFormField<TournamentStatus>(
                            value: status,
                            decoration: const InputDecoration(
                              icon: Icon(Icons.flag),
                              labelText: 'Status',
                              border: InputBorder.none,
                            ),
                            items: TournamentStatus.values.map((s) {
                              return DropdownMenuItem(
                                value: s,
                                child: Text(s.name),
                              );
                            }).toList(),
                            onChanged: (v) => status = v!,
                          ),
                        ),

                        _inputCard(
                          child: DropdownButtonFormField<String>(
                            value: type,
                            decoration: const InputDecoration(
                              icon: Icon(Icons.people),
                              labelText: 'Type',
                              border: InputBorder.none,
                            ),
                            items: const [
                              DropdownMenuItem(
                                  value: "Single", child: Text("Single")),
                              DropdownMenuItem(
                                  value: "Double", child: Text("Double")),
                              DropdownMenuItem(
                                  value: "Mixed", child: Text("Mixed")),
                              DropdownMenuItem(
                                  value: "Open", child: Text("Open")),
                            ],
                            onChanged: (v) => type = v!,
                          ),
                        ),

                        _inputCard(
                          child: DropdownButtonFormField<String>(
                            value: category,
                            decoration: const InputDecoration(
                              icon: Icon(Icons.category),
                              labelText: 'Category',
                              border: InputBorder.none,
                            ),
                            items: const [
                              DropdownMenuItem(
                                  value: "Junior", child: Text("Junior")),
                              DropdownMenuItem(
                                  value: "Open", child: Text("Open")),
                              DropdownMenuItem(
                                  value: "Veteran", child: Text("Veteran")),
                            ],
                            onChanged: (v) => category = v!,
                          ),
                        ),

                        _inputCard(
                          child: TextField(
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              icon: Icon(Icons.people_alt),
                              labelText: "Max Players",
                              border: InputBorder.none,
                            ),
                            onChanged: (v) => maxPlayers = int.tryParse(v),
                          ),
                        ),

                        _inputCard(
                          child: TextField(
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              icon: Icon(Icons.attach_money),
                              labelText: "Entry Fee",
                              border: InputBorder.none,
                            ),
                            onChanged: (v) => entryFee = double.tryParse(v),
                          ),
                        ),

                        _inputCard(
                          child: TextField(
                            controller: rules,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              icon: Icon(Icons.rule),
                              labelText: "Rules & Notes",
                              border: InputBorder.none,
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.orange,
                              padding:
                              const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: () async {
                              final svc = Provider.of<TournamentService>(
                                  context,
                                  listen: false);

                              final newTournament = Tournament(
                                id: tournament?.id ?? '',
                                name: name.text,
                                location: location.text,
                                startDate: start,
                                endDate: end,
                                status: status,
                                description: description.text,
                                registrationDeadline: regDeadline,
                                maxPlayers: maxPlayers,
                                entryFee: entryFee,
                                type: type,
                                category: category,
                                rules: rules.text,
                                createdBy:
                                tournament?.createdBy ?? uid,
                              );

                              if (tournament == null) {
                                await svc.addTournament(newTournament);
                              } else {
                                await svc.updateTournament(newTournament);
                              }

                              Navigator.pop(context);
                            },
                            child: const Text(
                              "Save Tournament",
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Future<void> _delete(BuildContext context, String id) async {
    final svc = Provider.of<TournamentService>(context, listen: false);
    await svc.deleteTournament(id);
  }
}

class _TournamentCard extends StatelessWidget {
  final Tournament t;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _TournamentCard({
    required this.t,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        title: Text(
          t.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '${t.location}\n${t.startDate.day}/${t.startDate.month}/${t.startDate.year} - '
              '${t.endDate.day}/${t.endDate.month}/${t.endDate.year}',
        ),
        isThreeLine: true,
        leading: const Icon(Icons.emoji_events, color: Colors.orange),
        trailing: PopupMenuButton(
          onSelected: (value) {
            if (value == 'edit') onEdit();
            if (value == 'delete') onDelete();
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text("Edit")),
            PopupMenuItem(value: 'delete', child: Text("Delete")),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text("No tournaments found"));
  }
}

// ---------------- HELPER UI WIDGETS ----------------
Widget _inputCard({required Widget child}) {
  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: Colors.grey.shade100,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: Colors.grey.shade300),
    ),
    child: child,
  );
}

Widget _dateTile({
  required String text,
  required IconData icon,
  required VoidCallback onTap,
}) {
  return Card(
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    child: ListTile(
      leading: Icon(icon, color: Colors.orange),
      title: Text(text),
      onTap: onTap,
    ),
  );
}
