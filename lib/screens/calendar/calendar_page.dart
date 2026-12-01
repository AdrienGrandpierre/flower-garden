import 'package:flutter/material.dart';

import '../../models/plant.dart';
import '../../theme.dart';
import '../../utils/labels.dart';
import '../../widgets/leaf_background.dart';
import '../../widgets/plant_image.dart';
import '../../widgets/soft_card.dart';
import '../../widgets/watering_badge.dart';
import '../plants/plant_detail_page.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({
    super.key,
    required this.plants,
    required this.onSave,
    required this.onDelete,
  });

  final List<Plant> plants;
  final ValueChanged<Plant> onSave;
  final ValueChanged<Plant> onDelete;

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  late DateTime _month;
  late DateTime _selectedDay;

  @override
  void initState() {
    super.initState();
    _goToToday();
  }

  void _goToToday() {
    final today = DateUtils.dateOnly(DateTime.now());
    _month = DateTime(today.year, today.month);
    _selectedDay = today;
  }

  void _changeMonth(int delta) =>
      setState(() => _month = DateUtils.addMonthsToMonthDate(_month, delta));

  /// Rien dans le passé (seul l'historique compte) ; aujourd'hui inclut les
  /// plantes en retard.
  bool _dueOn(Plant plant, DateTime day, DateTime today) {
    if (day.isBefore(today)) return false;
    if (DateUtils.isSameDay(day, today) && plant.daysUntilWatering(today) < 0) {
      return true;
    }
    return plant.needsWateringOn(day);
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

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final today = DateUtils.dateOnly(DateTime.now());
    final day = _selectedDay;
    final isPast = day.isBefore(today);
    final dueCount = widget.plants.where((p) => _dueOn(p, day, today)).length;
    final wateredCount = widget.plants.where((p) => p.wasWateredOn(day)).length;
    final plants = [...widget.plants]
      ..sort((a, b) {
        final due =
            (_dueOn(b, day, today) ? 1 : 0) - (_dueOn(a, day, today) ? 1 : 0);
        return due != 0 ? due : a.nextWatering.compareTo(b.nextWatering);
      });

    return LeafBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 32, 20, 24),
            children: [
              Text('Calendrier', style: textTheme.headlineLarge),
              const SizedBox(height: 4),
              Text(
                'Gérez et suivez les arrosages de vos plantes',
                style: textTheme.bodyLarge?.copyWith(color: AppColors.muted),
              ),
              const SizedBox(height: 20),
              SoftCard(
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        _MonthButton(
                          tooltip: 'Mois précédent',
                          icon: Icons.chevron_left,
                          onPressed: () => _changeMonth(-1),
                        ),
                        Expanded(
                          child: Center(
                            child: TextButton(
                              onPressed: () => setState(_goToToday),
                              child: Text(
                                localizations.formatMonthYear(_month),
                                style: textTheme.titleLarge?.copyWith(
                                  color: AppColors.forest,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                        _MonthButton(
                          tooltip: 'Mois suivant',
                          icon: Icons.chevron_right,
                          onPressed: () => _changeMonth(1),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onHorizontalDragEnd: (details) {
                        final velocity = details.primaryVelocity ?? 0;
                        if (velocity.abs() < 200) return;
                        _changeMonth(velocity < 0 ? 1 : -1);
                      },
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 480),
                          child: _buildMonthGrid(localizations, today),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const _Legend(),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text(
                capitalize(localizations.formatFullDate(day)),
                style: textTheme.titleLarge?.copyWith(
                  color: AppColors.forest,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: isPast
                    ? StatusPill(
                        icon: Icons.check_circle_outline,
                        label: wateredCount == 0
                            ? 'Aucun arrosage'
                            : '${plural(wateredCount, 'plante')} '
                                  'arrosée${wateredCount > 1 ? 's' : ''}',
                      )
                    : StatusPill(
                        icon: Icons.water_drop_outlined,
                        label: dueCount == 0
                            ? 'Rien à arroser'
                            : '${plural(dueCount, 'plante')} à arroser',
                      ),
              ),
              const SizedBox(height: 16),
              if (plants.isEmpty)
                Text(
                  "Aucune plante pour l'instant.",
                  style: textTheme.bodyLarge?.copyWith(color: AppColors.muted),
                ),
              for (final plant in plants)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SoftCard(
                    onTap: () => _openDetail(plant),
                    child: Row(
                      children: [
                        PlantImage(photo: plant.photo, size: 72, radius: 16),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                plant.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.titleMedium,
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
                              const SizedBox(height: 6),
                              _status(plant, day, today, localizations),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: AppColors.muted),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _status(
    Plant plant,
    DateTime day,
    DateTime today,
    MaterialLocalizations localizations,
  ) {
    if (plant.wasWateredOn(day)) {
      return StatusPill(
        icon: Icons.check_circle_outline,
        label: DateUtils.isSameDay(day, today)
            ? "Arrosée aujourd'hui"
            : 'Arrosée ce jour',
      );
    }
    final DateTime next;
    if (day.isAfter(today)) {
      if (plant.needsWateringOn(day)) {
        return const StatusPill(
          icon: Icons.water_drop_outlined,
          label: 'À arroser ce jour',
          alert: true,
        );
      }
      next = plant.nextWateringFrom(day);
    } else {
      final days = plant.daysUntilWatering(today);
      if (days <= 0) return WateringBadge(days: days);
      next = plant.nextWatering;
    }
    return StatusPill(
      icon: Icons.event_outlined,
      label: 'Prochain arrosage : ${localizations.formatMediumDate(next)}',
    );
  }

  Widget _buildMonthGrid(MaterialLocalizations localizations, DateTime today) {
    final firstWeekday = localizations.firstDayOfWeekIndex;
    final offset = DateUtils.firstDayOffset(
      _month.year,
      _month.month,
      localizations,
    );
    final daysInMonth = DateUtils.getDaysInMonth(_month.year, _month.month);

    return Column(
      children: [
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Text(
                  localizations.narrowWeekdays[(firstWeekday + i) % 7],
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge?.copyWith(color: AppColors.muted),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 7,
          childAspectRatio: 0.85,
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (var i = 0; i < offset; i++) const SizedBox.shrink(),
            for (var d = 1; d <= daysInMonth; d++)
              _buildDayCell(DateTime(_month.year, _month.month, d), today),
          ],
        ),
      ],
    );
  }

  Widget _buildDayCell(DateTime day, DateTime today) {
    final isSelected = DateUtils.isSameDay(day, _selectedDay);
    final isToday = DateUtils.isSameDay(day, today);
    final watered = widget.plants.any((p) => p.wasWateredOn(day));
    final due = widget.plants.where((p) => _dueOn(p, day, today)).toList();

    final Widget? marker;
    if (isSelected) {
      marker = due.isNotEmpty
          ? const Icon(Icons.water_drop_outlined, size: 16, color: Colors.white)
          : watered
          ? const Icon(Icons.check, size: 16, color: Colors.white)
          : null;
    } else {
      // Limité à 4 marques pour tenir dans la case.
      marker = Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (watered) const _DoneMark(),
          for (final plant in due.take(watered ? 3 : 4))
            _Dot(
              color: plant.daysUntilWatering(today) < 0
                  ? AppColors.overdue
                  : plant.color,
            ),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.all(2),
      child: Material(
        color: isSelected
            ? AppColors.forest
            : isToday
            ? AppColors.mint
            : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => setState(() => _selectedDay = day),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${day.day}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : const Color(0xFF1C211D),
                ),
              ),
              const SizedBox(height: 4),
              SizedBox(height: 16, child: marker),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthButton extends StatelessWidget {
  const _MonthButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.mint,
        foregroundColor: AppColors.forest,
      ),
      icon: Icon(icon),
      onPressed: onPressed,
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 7,
      height: 7,
      margin: const EdgeInsets.symmetric(horizontal: 1),
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _DoneMark extends StatelessWidget {
  const _DoneMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 15,
      height: 15,
      margin: const EdgeInsets.symmetric(horizontal: 1),
      decoration: const BoxDecoration(
        color: AppColors.forest,
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.check, size: 11, color: Colors.white),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    Widget item(Widget mark, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.mint.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceAround,
        spacing: 12,
        runSpacing: 6,
        children: [
          item(const _DoneMark(), 'Arrosage effectué'),
          item(const _Dot(color: AppColors.leaf), 'Arrosage à venir'),
          item(const _Dot(color: AppColors.overdue), 'Arrosage en retard'),
        ],
      ),
    );
  }
}
