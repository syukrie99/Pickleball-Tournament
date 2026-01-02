import 'package:flutter/material.dart';

class EmptyState extends StatelessWidget {
  final String title;
  final String message;
  final IconData icon;
  final Color iconColor;
  final Widget? actionButton;

  const EmptyState({
    required this.title,
    required this.message,
    this.icon = Icons.inbox,
    this.iconColor = Colors.grey,
    this.actionButton,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 80,
              color: iconColor.withOpacity(0.5),
            ),
            SizedBox(height: 16),
            Text(
              title,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8),
            Text(
              message,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            if (actionButton != null) ...[
              SizedBox(height: 24),
              actionButton!,
            ],
          ],
        ),
      ),
    );
  }
}

class TournamentEmptyState extends StatelessWidget {
  final VoidCallback? onCreateTournament;

  const TournamentEmptyState({this.onCreateTournament});

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      title: 'No Tournaments Found',
      message: 'There are no tournaments available at the moment. Check back later or create a new tournament.',
      icon: Icons.tour,
      iconColor: Colors.blue,
      actionButton: onCreateTournament != null
          ? ElevatedButton.icon(
        onPressed: onCreateTournament,
        icon: Icon(Icons.add),
        label: Text('Create Tournament'),
      )
          : null,
    );
  }
}

class MatchEmptyState extends StatelessWidget {
  const MatchEmptyState();

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      title: 'No Matches Scheduled',
      message: 'No matches have been scheduled for this tournament yet.',
      icon: Icons.sports,
      iconColor: Colors.green,
    );
  }
}

class UserEmptyState extends StatelessWidget {
  const UserEmptyState();

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      title: 'No Users Found',
      message: 'No users match the current filter criteria.',
      icon: Icons.people,
      iconColor: Colors.orange,
    );
  }
}