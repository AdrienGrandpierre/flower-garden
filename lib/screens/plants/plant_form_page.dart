import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/plant_photos.dart';
import '../../models/plant.dart';
import '../../theme.dart';
import '../../widgets/color_wheel.dart';
import '../../widgets/leaf_background.dart';
import '../../widgets/plant_image.dart';
import '../photo/camera_page.dart';
import '../photo/crop_page.dart';

/// Ajout ou modification d'une plante ; renvoie la plante via `Navigator.pop`.
class PlantFormPage extends StatefulWidget {
  const PlantFormPage({super.key, this.plant, required this.defaultColor});

  final Plant? plant;
  final Color defaultColor;

  @override
  State<PlantFormPage> createState() => _PlantFormPageState();
}

class _PlantFormPageState extends State<PlantFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.plant?.name);
  late final _species = TextEditingController(text: widget.plant?.species);
  late final _interval = TextEditingController(
    text: '${widget.plant?.wateringIntervalDays ?? 7}',
  );
  late DateTime _lastWatered =
      widget.plant?.lastWatered ?? DateUtils.dateOnly(DateTime.now());
  late Color _color = widget.plant?.color ?? widget.defaultColor;
  final _random = math.Random();
  late String? _photo = widget.plant?.photo;
  // JPEG écrit dans le dossier des photos seulement à l'enregistrement.
  Uint8List? _picked;
  final _picker = ImagePicker();
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _species.dispose();
    _interval.dispose();
    super.dispose();
  }

  ImageProvider? get _photoImage {
    if (_picked case final picked?) return MemoryImage(picked);
    if (_photo case final photo?) return FileImage(PlantPhotos.file(photo));
    return null;
  }

  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (CameraPage.supported)
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Prendre une photo'),
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choisir dans la galerie'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            if (_photoImage != null)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('Retirer la photo'),
                onTap: () {
                  Navigator.pop(context);
                  setState(() {
                    _picked = null;
                    _photo = null;
                  });
                },
              ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    final photo = await switch (source) {
      ImageSource.camera => Navigator.push<Uint8List>(
        context,
        MaterialPageRoute(builder: (context) => const CameraPage()),
      ),
      ImageSource.gallery => _pickFromGallery(),
    };
    if (photo != null && mounted) setState(() => _picked = photo);
  }

  Future<Uint8List?> _pickFromGallery() async {
    try {
      // Marge au-delà des 1080 px finaux pour zoomer au recadrage.
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2160,
        maxHeight: 2160,
      );
      if (file == null || !mounted) return null;
      return Navigator.push<Uint8List>(
        context,
        MaterialPageRoute(builder: (context) => CropPage(file: file)),
      );
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              "Galerie indisponible : vérifie les autorisations de l'app.",
            ),
          ),
        );
      }
      return null;
    }
  }

  int? get _intervalDays {
    final days = int.tryParse(_interval.text);
    return days != null && days >= 1 ? days : null;
  }

  void _stepInterval(int delta) {
    final days = ((_intervalDays ?? 1) + delta).clamp(1, 999);
    setState(() => _interval.text = '$days');
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _lastWatered,
      firstDate: DateTime(2000),
      lastDate: DateUtils.dateOnly(DateTime.now()),
    );
    if (picked != null) setState(() => _lastWatered = picked);
  }

  Future<void> _pickColor() async {
    var picked = HSVColor.fromColor(_color);
    final result = await showDialog<Color>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Couleur'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 220,
                height: 48,
                decoration: BoxDecoration(
                  color: picked.toColor(),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ColorWheel(
                color: picked,
                onChanged: (color) => setDialogState(() => picked = color),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, picked.toColor()),
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    );
    if (result != null) setState(() => _color = result);
  }

  // Saturation ≥ 0,5 pour éviter les couleurs trop pâles.
  void _randomColor() => setState(
    () => _color = HSVColor.fromAHSV(
      1,
      _random.nextDouble() * 360,
      0.5 + _random.nextDouble() * 0.5,
      wheelBrightness,
    ).toColor(),
  );

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    _saving = true;
    final picked = _picked;
    final photo = picked == null ? _photo : await PlantPhotos.save(picked);
    if (!mounted) return;
    final plant = widget.plant;
    final name = _name.text.trim();
    final species = _species.text.trim();
    final interval = int.parse(_interval.text);
    Navigator.pop(
      context,
      plant == null
          ? Plant(
              id: DateTime.now().microsecondsSinceEpoch.toString(),
              name: name,
              species: species,
              wateringIntervalDays: interval,
              wateringHistory: [_lastWatered],
              color: _color,
              photo: photo,
            )
          // La date saisie remplace le dernier arrosage de l'historique.
          : plant.copyWith(
              name: name,
              species: species,
              wateringIntervalDays: interval,
              wateringHistory: [_lastWatered, ...plant.wateringHistory.skip(1)],
              color: _color,
              photo: () => photo,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final isNew = widget.plant == null;
    final days = _intervalDays;

    return LeafBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(isNew ? 'Nouvelle plante' : 'Modifier la plante'),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              if (PlantPhotos.supported) ...[
                _PhotoFrame(image: _photoImage, onTap: _pickPhoto),
                const SizedBox(height: 8),
                Text(
                  _photoImage == null
                      ? 'Ajouter une photo'
                      : 'Changer la photo',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.forest,
                  ),
                ),
                const SizedBox(height: 20),
              ],
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(
                  labelText: 'Nom de la plante *',
                  prefixIcon: Icon(Icons.eco_outlined),
                ),
                textCapitalization: TextCapitalization.sentences,
                validator: (value) => (value == null || value.trim().isEmpty)
                    ? 'Indiquez un nom'
                    : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _species,
                decoration: const InputDecoration(
                  labelText: 'Espèce (optionnel)',
                  prefixIcon: Icon(Icons.local_florist_outlined),
                ),
                textCapitalization: TextCapitalization.sentences,
              ),
              const _SectionTitle(
                icon: Icons.calendar_month_outlined,
                title: "Fréquence d'arrosage",
              ),
              _Box(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Flexible(
                      child: Text('Tous les', style: TextStyle(fontSize: 16)),
                    ),
                    const SizedBox(width: 8),
                    IconButton.outlined(
                      tooltip: 'Moins',
                      onPressed: (days ?? 1) > 1
                          ? () => _stepInterval(-1)
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 64,
                      child: TextFormField(
                        controller: _interval,
                        textAlign: TextAlign.center,
                        style: textTheme.titleMedium,
                        decoration: InputDecoration(
                          fillColor: AppColors.mint,
                          isDense: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(3),
                        ],
                        onChanged: (_) => setState(() {}),
                        validator: (_) =>
                            _intervalDays == null ? 'Min. 1' : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.outlined(
                      tooltip: 'Plus',
                      onPressed: () => _stepInterval(1),
                      icon: const Icon(Icons.add),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        days == 1 ? 'jour' : 'jours',
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                  ],
                ),
              ),
              const _SectionTitle(
                icon: Icons.water_drop_outlined,
                title: 'Dernier arrosage',
              ),
              _Box(
                onTap: _pickDate,
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      color: AppColors.forest,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        localizations.formatFullDate(_lastWatered),
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                    const Icon(Icons.edit_calendar_outlined),
                  ],
                ),
              ),
              if (days != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.event_outlined,
                      size: 20,
                      color: AppColors.forest,
                    ),
                    const SizedBox(width: 8),
                    const Text('Prochain arrosage'),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.mint,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          localizations.formatFullDate(
                            DateUtils.addDaysToDate(_lastWatered, days),
                          ),
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.forest,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const _SectionTitle(
                icon: Icons.palette_outlined,
                title: 'Couleur dans le calendrier',
              ),
              _Box(
                onTap: _pickColor,
                padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: _color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Choisir sur la roue',
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Couleur aléatoire',
                      icon: const Icon(Icons.shuffle),
                      onPressed: _randomColor,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size(64, 56)),
              onPressed: _submit,
              icon: Icon(isNew ? Icons.eco_outlined : Icons.check),
              label: Text(
                isNew ? 'Ajouter ma plante' : 'Enregistrer les modifications',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 22, 4, 10),
      child: Row(
        children: [
          Icon(icon, color: AppColors.forest),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(color: AppColors.forest),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cadre blanc arrondi bordé, comme les champs de saisie.
class _Box extends StatelessWidget {
  const _Box({
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFD6D6CF)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Cadre photo carré : la photo ou l'illustration, avec un bouton appareil.
class _PhotoFrame extends StatelessWidget {
  const _PhotoFrame({required this.image, required this.onTap});

  final ImageProvider? image;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox.square(
        dimension: 200,
        child: Material(
          color: AppColors.mint,
          borderRadius: BorderRadius.circular(28),
          clipBehavior: Clip.antiAlias,
          child: Ink.image(
            image: image ?? placeholderPlant,
            fit: BoxFit.cover,
            child: InkWell(
              onTap: onTap,
              child: const Align(
                alignment: Alignment.bottomRight,
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.card,
                    child: Icon(
                      Icons.photo_camera_outlined,
                      color: AppColors.forest,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
