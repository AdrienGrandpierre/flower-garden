import 'package:flutter/material.dart';

import '../../models/plant.dart';
import '../../theme.dart';
import '../../utils/labels.dart';
import '../../widgets/confirm_delete_dialog.dart';
import '../../widgets/leaf_background.dart';
import '../../widgets/plant_image.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/watering_badge.dart';
import 'plant_form_page.dart';

/// Page perso d'une plante : infos, historique d'arrosage, accès à l'édition.
class PlantDetailPage extends StatefulWidget {
  const PlantDetailPage({
    super.key,
    required this.plant,
    required this.onSave,
    required this.onDelete,
  });

  final Plant plant;
  final ValueChanged<Plant> onSave;
  final ValueChanged<Plant> onDelete;

  @override
  State<PlantDetailPage> createState() => _PlantDetailPageState();
}

class _PlantDetailPageState extends State<PlantDetailPage> {
  late Plant _plant = widget.plant;

  void _save(Plant plant) {
    setState(() => _plant = plant);
    widget.onSave(plant);
  }

  Future<void> _edit() async {
    final result = await Navigator.of(context).push<Plant>(
      MaterialPageRoute(
        builder: (_) =>
            PlantFormPage(plant: _plant, defaultColor: _plant.color),
      ),
    );
    if (result != null) _save(result);
  }

  Future<void> _delete() async {
    if (!await confirmDeletePlant(context, _plant) || !mounted) return;
    widget.onDelete(_plant);
    Navigator.pop(context);
  }

  void _deleteWatering(DateTime day) => _save(
    _plant.copyWith(
      wateringHistory: _plant.wateringHistory.where((d) => d != day),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final today = DateUtils.dateOnly(DateTime.now());
    final wateredToday = _plant.wasWateredOn(today);

    return LeafBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(_plant.name),
          actions: [
            IconButton(
              tooltip: 'Modifier',
              icon: const Icon(Icons.edit_outlined),
              onPressed: _edit,
            ),
            PopupMenuButton<String>(
              tooltip: 'Options',
              onSelected: (_) => _delete(),
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'delete',
                  child: ListTile(
                    leading: Icon(Icons.delete_outline),
                    title: Text('Supprimer'),
                  ),
                ),
              ],
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Center(
              child: PlantImage(photo: _plant.photo, size: 220, radius: 28),
            ),
            const SizedBox(height: 16),
            Text(
              _plant.name,
              textAlign: TextAlign.center,
              style: textTheme.headlineMedium,
            ),
            if (_plant.species.isNotEmpty)
              Text(
                _plant.species,
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w500,
                ),
              ),
            const SizedBox(height: 12),
            Center(child: WateringBadge(days: _plant.daysUntilWatering(today))),
            const SizedBox(height: 20),
            SizedBox(
              height: 56,
              child: wateredToday
                  ? FilledButton.tonalIcon(
                      onPressed: null,
                      icon: const Icon(Icons.check),
                      label: const Text("Arrosée aujourd'hui"),
                    )
                  : FilledButton.icon(
                      onPressed: () => _save(_plant.wateredOn(today)),
                      icon: const Icon(Icons.water_drop_outlined),
                      label: const Text("J'ai arrosé ma plante"),
                    ),
            ),
            const SizedBox(height: 20),
            _InfoCard(plant: _plant, today: today),
            const SizedBox(height: 16),
            SoftCard(
              padding: const EdgeInsets.fromLTRB(20, 18, 12, 12),
              child: _History(
                history: _plant.wateringHistory,
                onDelete: _deleteWatering,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fréquence, dernier et prochain arrosage sur trois colonnes.
class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.plant, required this.today});

  final Plant plant;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final days = plant.daysUntilWatering(today);
    final divider = VerticalDivider(
      width: 1,
      color: AppColors.forest.withValues(alpha: 0.15),
    );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 4),
      decoration: BoxDecoration(
        color: AppColors.mint,
        borderRadius: BorderRadius.circular(24),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _InfoItem(
                icon: Icons.repeat_rounded,
                label: 'Fréquence',
                value: frequencyLabel(plant.wateringIntervalDays),
              ),
            ),
            divider,
            Expanded(
              child: _InfoItem(
                icon: Icons.calendar_today_outlined,
                label: 'Dernier arrosage',
                value: shortDateWithYear(localizations, plant.lastWatered),
              ),
            ),
            divider,
            Expanded(
              child: _InfoItem(
                icon: Icons.event_outlined,
                label: 'Prochain arrosage',
                value: switch (days) {
                  < 0 => 'En retard',
                  0 => "Aujourd'hui",
                  _ => shortDateWithYear(localizations, plant.nextWatering),
                },
                alert: days <= 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({
    required this.icon,
    required this.label,
    required this.value,
    this.alert = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final color = alert ? AppColors.overdue : AppColors.forest;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.forest,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: alert ? AppColors.overdue : null,
              fontWeight: alert ? FontWeight.w700 : null,
            ),
          ),
        ],
      ),
    );
  }
}

/// Historique en frise : la plus récente en haut.
class _History extends StatelessWidget {
  const _History({required this.history, required this.onDelete});

  final List<DateTime> history;
  final ValueChanged<DateTime> onDelete;

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final line = AppColors.forest.withValues(alpha: 0.2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Historique des arrosages',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(color: AppColors.forest),
        ),
        const SizedBox(height: 12),
        for (final (i, day) in history.indexed)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 28,
                  child: Column(
                    children: [
                      Container(
                        width: 2,
                        height: 12,
                        color: i == 0 ? Colors.transparent : line,
                      ),
                      Icon(
                        Icons.check_circle,
                        size: 22,
                        color: i == 0 ? AppColors.forest : AppColors.leaf,
                      ),
                      Expanded(
                        child: Container(
                          width: 2,
                          color: i == history.length - 1
                              ? Colors.transparent
                              : line,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Container(
                      padding: const EdgeInsets.only(left: 16),
                      decoration: BoxDecoration(
                        color: AppColors.pill,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              capitalize(localizations.formatFullDate(day)),
                              style: TextStyle(
                                fontWeight: i == 0 ? FontWeight.w700 : null,
                              ),
                            ),
                          ),
                          // Le dernier arrosage restant est obligatoire.
                          IconButton(
                            tooltip: 'Supprimer',
                            visualDensity: VisualDensity.compact,
                            iconSize: 18,
                            color: AppColors.muted,
                            icon: const Icon(Icons.close),
                            onPressed: history.length > 1
                                ? () => onDelete(day)
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
