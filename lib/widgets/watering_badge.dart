import 'package:flutter/material.dart';

import '../theme.dart';
import '../utils/labels.dart';

/// Pastille arrondie icône + texte : saumon si [alert], vert sinon.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.icon,
    required this.label,
    this.alert = false,
  });

  final IconData icon;
  final String label;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final foreground = alert ? AppColors.onPeach : AppColors.forest;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: alert ? AppColors.peach : AppColors.mint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: foreground),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: foreground,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// État d'arrosage du jour selon le nombre de jours restants.
class WateringBadge extends StatelessWidget {
  const WateringBadge({super.key, required this.days});

  /// Négatif en retard.
  final int days;

  @override
  Widget build(BuildContext context) => switch (days) {
    < 0 => StatusPill(
      icon: Icons.water_drop_outlined,
      label: 'En retard de ${plural(-days, 'jour')}',
      alert: true,
    ),
    0 => const StatusPill(
      icon: Icons.water_drop_outlined,
      label: "À arroser aujourd'hui",
      alert: true,
    ),
    1 => const StatusPill(icon: Icons.event_outlined, label: 'Demain'),
    _ => StatusPill(icon: Icons.event_outlined, label: 'Dans $days jours'),
  };
}
