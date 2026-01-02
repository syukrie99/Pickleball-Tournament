import 'package:flutter/material.dart';
import '../models/match.dart';

class MatchCard extends StatelessWidget {
  final Match match;

  const MatchCard({required this.match});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Match header with status
            Row(
              children: [
                Chip(
                  label: Text(
                    match.status.displayName,
                    style: TextStyle(color: Colors.white, fontSize: 10),
                  ),
                  backgroundColor: match.status.color,
                ),
                Spacer(),
                Text(
                  _formatDateTime(match.scheduledTime),
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),

            // Teams and scores
            Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        match.team1Name,
                        style: TextStyle(
                          fontWeight: match.winnerId == match.team1Id
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: match.winnerId == match.team1Id
                              ? Colors.green
                              : Colors.black,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 4),
                      Text(
                        match.team1Score?.toString() ?? '-',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: match.winnerId == match.team1Id
                              ? Colors.green
                              : Colors.black,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'VS',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        match.team2Name,
                        style: TextStyle(
                          fontWeight: match.winnerId == match.team2Id
                              ? FontWeight.bold
                              : FontWeight.normal,
                          color: match.winnerId == match.team2Id
                              ? Colors.green
                              : Colors.black,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 4),
                      Text(
                        match.team2Score?.toString() ?? '-',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: match.winnerId == match.team2Id
                              ? Colors.green
                              : Colors.black,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            SizedBox(height: 12),

            // Match details
            Row(
              children: [
                Icon(Icons.place, size: 14, color: Colors.grey),
                SizedBox(width: 4),
                Text(
                  match.court,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                Spacer(),
                if (match.duration != null) ...[
                  Icon(Icons.timer, size: 14, color: Colors.grey),
                  SizedBox(width: 4),
                  Text(
                    '${match.duration!.inMinutes} min',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ],
            ),

            // Winner announcement
            if (match.isCompleted && match.winnerName != null) ...[
              SizedBox(height: 8),
              Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: Colors.green[200]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.emoji_events, size: 16, color: Colors.green),
                    SizedBox(width: 8),
                    Text(
                      'Winner: ${match.winnerName!}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.green[800],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Action buttons for in-progress matches
            if (match.isInProgress) ...[
              SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  ElevatedButton.icon(
                    onPressed: () {
                      _showScoreInputDialog(context, match);
                    },
                    icon: Icon(Icons.score, size: 16),
                    label: Text('Update Score'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () {
                      _completeMatch(context, match);
                    },
                    icon: Icon(Icons.check, size: 16),
                    label: Text('Complete'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showScoreInputDialog(BuildContext context, Match match) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Update Match Score'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${match.team1Name} vs ${match.team2Name}'),
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    Text(match.team1Name),
                    SizedBox(height: 8),
                    Container(
                      width: 60,
                      child: TextFormField(
                        initialValue: match.team1Score?.toString() ?? '0',
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                Text('-', style: TextStyle(fontSize: 20)),
                Column(
                  children: [
                    Text(match.team2Name),
                    SizedBox(height: 8),
                    Container(
                      width: 60,
                      child: TextFormField(
                        initialValue: match.team2Score?.toString() ?? '0',
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        decoration: InputDecoration(
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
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
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Score updated successfully')),
              );
            },
            child: Text('Update Score'),
          ),
        ],
      ),
    );
  }

  void _completeMatch(BuildContext context, Match match) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Complete Match'),
        content: Text('Mark this match as completed?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Match marked as completed')),
              );
            },
            child: Text('Complete'),
          ),
        ],
      ),
    );
  }

  String _formatDateTime(DateTime date) {
    return '${date.day}/${date.month}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}