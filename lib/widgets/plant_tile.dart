import 'package:flutter/material.dart';

import '../models/plant.dart';
import '../theme.dart';
import '../utils/labels.dart';
import 'plant_image.dart';
import 'soft_card.dart';
import 'watering_badge.dart';
import 'watering_drop.dart';

/// Carte d'une plante dans la liste : photo, état et bouton « Arroser ».
class PlantTile extends StatelessWidget {
  const PlantTile({
    super.key,
    required this.plant,
    required this.today,
    required this.onTap,
    required this.onWater,
    required this.onEdit,
    required this.onDelete,
  });

  final Plant plant;
  final DateTime today;
  final VoidCallback onTap;
  final VoidCallback onWater;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final days = plant.daysUntilWatering(today);
    final due = days <= 0;
    const buttonSize = Size(64, 42);
    final drop = WateringDrop(
      level: plant.waterLevel(today),
      size: 20,
      color: due ? Colors.white : AppColors.forest,
    );

    return SoftCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PlantImage(photo: plant.photo, size: 116, radius: 18),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        plant.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleLarge?.copyWith(
                          color: AppColors.forest,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    _PlantMenu(onEdit: onEdit, onDelete: onDelete),
                  ],
                ),
                if (plant.species.isNotEmpty)
                  Text(
                    plant.species,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                const SizedBox(height: 8),
                WateringBadge(days: days),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.repeat_rounded,
                      size: 18,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      frequencyLabel(plant.wateringIntervalDays),
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: due
                      ? FilledButton.icon(
                          style: FilledButton.styleFrom(
                            minimumSize: buttonSize,
                          ),
                          onPressed: onWater,
                          icon: drop,
                          label: const Text('Arroser'),
                        )
                      : OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: buttonSize,
                          ),
                          onPressed: onWater,
                          icon: drop,
                          label: const Text('Arroser'),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _MenuAction { edit, delete }

class _PlantMenu extends StatelessWidget {
  const _PlantMenu({required this.onEdit, required this.onDelete});

  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 32,
      child: PopupMenuButton<_MenuAction>(
        padding: EdgeInsets.zero,
        tooltip: 'Options',
        icon: const Icon(Icons.more_vert),
        onSelected: (action) => switch (action) {
          _MenuAction.edit => onEdit(),
          _MenuAction.delete => onDelete(),
        },
        itemBuilder: (context) => const [
          PopupMenuItem(
            value: _MenuAction.edit,
            child: ListTile(
              leading: Icon(Icons.edit_outlined),
              title: Text('Modifier'),
            ),
          ),
          PopupMenuItem(
            value: _MenuAction.delete,
            child: ListTile(
              leading: Icon(Icons.delete_outline),
              title: Text('Supprimer'),
            ),
          ),
        ],
      ),
    );
  }
}
