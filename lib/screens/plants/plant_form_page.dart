import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/plant_photos.dart';
import '../../models/plant.dart';
import '../../widgets/color_wheel.dart';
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
    text: widget.plant?.wateringIntervalDays.toString(),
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

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.plant == null ? 'Nouvelle plante' : 'Modifier la plante',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (PlantPhotos.supported) ...[
              _PhotoFrame(image: _photoImage, onTap: _pickPhoto),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Nom',
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.sentences,
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Indique un nom'
                  : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _species,
              decoration: const InputDecoration(
                labelText: 'Espèce (optionnel)',
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _interval,
              decoration: const InputDecoration(
                labelText: "Fréquence d'arrosage",
                suffixText: 'jours',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: (value) {
                final days = int.tryParse(value ?? '');
                return days == null || days < 1 ? 'Au moins 1 jour' : null;
              },
            ),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.water_drop_outlined),
              title: const Text('Dernier arrosage'),
              subtitle: Text(localizations.formatFullDate(_lastWatered)),
              trailing: const Icon(Icons.edit_calendar),
              onTap: _pickDate,
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _color,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
              ),
              title: const Text('Couleur'),
              onTap: _pickColor,
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Choisir sur la roue',
                    icon: const Icon(Icons.palette_outlined),
                    onPressed: _pickColor,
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
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: _submit,
            child: const Text('Enregistrer'),
          ),
        ),
      ),
    );
  }
}

/// Cadre photo carré : aperçu de la photo, ou invitation à en ajouter une.
class _PhotoFrame extends StatelessWidget {
  const _PhotoFrame({required this.image, required this.onTap});

  final ImageProvider? image;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final image = this.image;
    return Center(
      child: SizedBox.square(
        dimension: 240,
        child: Material(
          color: colors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: image == null
              ? InkWell(
                  onTap: onTap,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_a_photo_outlined,
                        size: 48,
                        color: colors.onSurfaceVariant,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Ajouter une photo',
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                )
              : Ink.image(
                  image: image,
                  fit: BoxFit.cover,
                  child: InkWell(
                    onTap: onTap,
                    child: Align(
                      alignment: Alignment.bottomRight,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: CircleAvatar(
                          backgroundColor: colors.surface,
                          child: Icon(Icons.edit, color: colors.onSurface),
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
