import 'package:flutter/material.dart';

import '../../models/plant.dart';
import '../../theme.dart';
import '../../utils/labels.dart';
import '../../widgets/confirm_delete_dialog.dart';
import '../../widgets/leaf_background.dart';
import '../../widgets/plant_image.dart';
import '../../widgets/plant_tile.dart';
import 'plant_detail_page.dart';
import 'plant_form_page.dart';

enum _SortOrder { nextWatering, name }

/// Accueil : résumé du jour et liste des plantes.
class PlantListPage extends StatefulWidget {
  const PlantListPage({
    super.key,
    required this.plants,
    required this.onSave,
    required this.onDelete,
    required this.onWater,
  });

  final List<Plant> plants;
  final ValueChanged<Plant> onSave;
  final ValueChanged<Plant> onDelete;
  final ValueChanged<Plant> onWater;

  @override
  State<PlantListPage> createState() => _PlantListPageState();
}

class _PlantListPageState extends State<PlantListPage> {
  var _sort = _SortOrder.nextWatering;

  Future<void> _openForm([Plant? plant]) async {
    final plants = widget.plants;
    final result = await Navigator.of(context).push<Plant>(
      MaterialPageRoute(
        builder: (_) => PlantFormPage(
          plant: plant,
          defaultColor:
              plant?.color ?? plantColors[plants.length % plantColors.length],
        ),
      ),
    );
    if (result != null) widget.onSave(result);
  }

  void _openDetail(Plant plant) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlantDetailPage(
          plant: plant,
          onSave: widget.onSave,
          onDelete: widget.onDelete,
        ),
      ),
    );
  }

  Future<void> _delete(Plant plant) async {
    if (await confirmDeletePlant(context, plant)) widget.onDelete(plant);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final today = DateUtils.dateOnly(DateTime.now());
    final plants = widget.plants;
    final sorted = [...plants]
      ..sort(
        (a, b) => switch (_sort) {
          _SortOrder.nextWatering => a.nextWatering.compareTo(b.nextWatering),
          _SortOrder.name => a.name.toLowerCase().compareTo(
            b.name.toLowerCase(),
          ),
        },
      );
    final toWater = plants.where((p) => p.daysUntilWatering(today) <= 0);

    return LeafBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        floatingActionButton: FloatingActionButton(
          tooltip: 'Ajouter une plante',
          onPressed: _openForm,
          child: const Icon(Icons.add, size: 32),
        ),
        body: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 120),
            children: [
              Row(
                children: [
                  Text('Bonjour', style: textTheme.headlineLarge),
                  const SizedBox(width: 10),
                  const Icon(Icons.eco, color: AppColors.leaf, size: 34),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                plants.isEmpty
                    ? 'Bienvenue dans votre jardin !'
                    : toWater.isEmpty
                    ? 'Toutes vos plantes sont hydratées.'
                    : 'Vos plantes ont besoin de vous !',
                style: textTheme.titleMedium?.copyWith(
                  color: AppColors.muted,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 20),
              _SummaryCard(plantCount: plants.length, toWater: toWater.length),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Mes plantes',
                      style: textTheme.headlineSmall?.copyWith(
                        color: AppColors.forest,
                      ),
                    ),
                  ),
                  PopupMenuButton<_SortOrder>(
                    tooltip: 'Trier',
                    icon: const Icon(Icons.tune),
                    initialValue: _sort,
                    onSelected: (sort) => setState(() => _sort = sort),
                    itemBuilder: (context) => const [
                      PopupMenuItem(
                        value: _SortOrder.nextWatering,
                        child: Text('Trier par prochain arrosage'),
                      ),
                      PopupMenuItem(
                        value: _SortOrder.name,
                        child: Text('Trier par nom'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (sorted.isEmpty) _EmptyState(onAdd: _openForm),
              for (final plant in sorted)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Dismissible(
                    key: ValueKey(plant.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      decoration: BoxDecoration(
                        color: AppColors.peach,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: const Icon(
                        Icons.delete_outline,
                        color: AppColors.onPeach,
                      ),
                    ),
                    confirmDismiss: (_) => confirmDeletePlant(context, plant),
                    onDismissed: (_) => widget.onDelete(plant),
                    child: PlantTile(
                      plant: plant,
                      today: today,
                      onTap: () => _openDetail(plant),
                      onWater: () => widget.onWater(plant),
                      onEdit: () => _openForm(plant),
                      onDelete: () => _delete(plant),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.plantCount, required this.toWater});

  final int plantCount;
  final int toWater;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.mint,
        borderRadius: BorderRadius.circular(24),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _SummaryItem(
                icon: Icons.eco_outlined,
                title: plural(plantCount, 'plante'),
                subtitle: 'dans votre collection',
              ),
            ),
            VerticalDivider(
              width: 1,
              color: AppColors.forest.withValues(alpha: 0.15),
            ),
            Expanded(
              child: _SummaryItem(
                icon: Icons.water_drop_outlined,
                title: '$toWater à arroser',
                subtitle: "aujourd'hui",
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  const _SummaryItem({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Icon(icon, size: 34, color: AppColors.forest),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleMedium?.copyWith(
                    color: AppColors.forest,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  subtitle,
                  style: textTheme.bodySmall?.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        const SizedBox(height: 16),
        const PlantImage(photo: null, size: 180, radius: 28),
        const SizedBox(height: 20),
        Text(
          "Aucune plante pour l'instant",
          style: textTheme.titleLarge?.copyWith(color: AppColors.forest),
        ),
        const SizedBox(height: 4),
        Text(
          'Ajoutez votre première plante pour recevoir vos rappels.',
          textAlign: TextAlign.center,
          style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: 20),
        Center(
          child: FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: const Text('Ajouter une plante'),
          ),
        ),
      ],
    );
  }
}
