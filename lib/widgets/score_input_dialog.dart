import 'package:flutter/material.dart';

class ScoreInputDialog extends StatefulWidget {
  final String team1Name;
  final String team2Name;
  final int? initialTeam1Score;
  final int? initialTeam2Score;

  const ScoreInputDialog({
    required this.team1Name,
    required this.team2Name,
    this.initialTeam1Score,
    this.initialTeam2Score,
  });

  @override
  _ScoreInputDialogState createState() => _ScoreInputDialogState();
}

class _ScoreInputDialogState extends State<ScoreInputDialog> {
  final TextEditingController _team1Controller = TextEditingController();
  final TextEditingController _team2Controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _team1Controller.text = widget.initialTeam1Score?.toString() ?? '0';
    _team2Controller.text = widget.initialTeam2Score?.toString() ?? '0';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Enter Match Score'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${widget.team1Name} vs ${widget.team2Name}'),
          SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Column(
                children: [
                  Text(
                    widget.team1Name,
                    style: TextStyle(fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 10),
                  Container(
                    width: 80,
                    child: TextFormField(
                      controller: _team1Controller,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(),
                        labelText: 'Score',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Enter score';
                        }
                        if (int.tryParse(value) == null) {
                          return 'Enter valid number';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              Text(
                '-',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              Column(
                children: [
                  Text(
                    widget.team2Name,
                    style: TextStyle(fontWeight: FontWeight.bold),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 10),
                  Container(
                    width: 80,
                    child: TextFormField(
                      controller: _team2Controller,
                      keyboardType: TextInputType.number,
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(
                        border: OutlineInputBorder(),
                        labelText: 'Score',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Enter score';
                        }
                        if (int.tryParse(value) == null) {
                          return 'Enter valid number';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: 16),
          Text(
            'Enter the final scores for both teams',
            style: TextStyle(color: Colors.grey[600], fontSize: 12),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final team1Score = int.tryParse(_team1Controller.text) ?? 0;
            final team2Score = int.tryParse(_team2Controller.text) ?? 0;

            if (team1Score < 0 || team2Score < 0) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Scores cannot be negative')),
              );
              return;
            }

            Navigator.pop(context, {
              'team1Score': team1Score,
              'team2Score': team2Score,
            });
          },
          child: Text('Save Scores'),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _team1Controller.dispose();
    _team2Controller.dispose();
    super.dispose();
  }
}