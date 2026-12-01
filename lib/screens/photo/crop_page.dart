import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../data/plant_photos.dart';
import '../../widgets/leaf_background.dart';

/// Recadrage carré d'une photo : l'image entière reste visible, voilée hors du
/// carré gardé (pincer pour zoomer, glisser pour déplacer).
/// Renvoie la photo (JPEG) via `Navigator.pop`.
class CropPage extends StatefulWidget {
  const CropPage({super.key, required this.file});

  final XFile file;

  @override
  State<CropPage> createState() => _CropPageState();
}

class _CropPageState extends State<CropPage> {
  ui.Image? _image;
  bool _saving = false;

  // Cadrage, indépendant de l'écran : zoom (1 = carré sur tout le petit côté)
  // et centre du carré, en pixels de l'image.
  double _zoom = 1;
  Offset _center = Offset.zero;

  // Mise en page : centre du carré à l'écran, pixels d'écran par pixel
  // d'image au zoom 1.
  Offset _origin = Offset.zero;
  double _base = 1;

  // Geste en cours : échelle déjà appliquée, point de l'image sous les doigts.
  double _lastScale = 1;
  Offset _focus = Offset.zero;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final image = await decodeImageFromList(await widget.file.readAsBytes());
    if (!mounted) {
      image.dispose();
      return;
    }
    setState(() {
      _image = image;
      _center = Offset(image.width / 2, image.height / 2);
    });
  }

  double get _minSide => math.min(_image!.width, _image!.height).toDouble();

  Offset _toImage(Offset point) =>
      _center + (point - _origin) / (_base * _zoom);

  void _onScaleStart(ScaleStartDetails details) {
    _lastScale = 1;
    _focus = _toImage(details.localFocalPoint);
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    final image = _image!;
    setState(() {
      _zoom = clampDouble(_zoom * details.scale / _lastScale, 1, 5);
      _lastScale = details.scale;
      // Le point tenu reste sous les doigts, tant que le carré reste dans l'image.
      final center =
          _focus - (details.localFocalPoint - _origin) / (_base * _zoom);
      final half = _minSide / _zoom / 2;
      _center = Offset(
        clampDouble(center.dx, half, image.width - half),
        clampDouble(center.dy, half, image.height - half),
      );
      _focus = _toImage(details.localFocalPoint);
    });
  }

  Future<void> _crop(ui.Image image) async {
    setState(() => _saving = true);
    final side = _minSide / _zoom;
    final photo = await PlantPhotos.cropSquare(
      image,
      Rect.fromCenter(center: _center, width: side, height: side),
    );
    if (mounted) Navigator.pop(context, photo);
  }

  Widget _editor(ui.Image image, Size size) {
    // Au zoom 1, l'image entière tient à l'écran, avec 16 px de marge.
    _base = math.min(
      (size.width - 32) / image.width,
      (size.height - 32) / image.height,
    );
    _origin = size.center(Offset.zero);
    final scale = _base * _zoom;
    final side = _base * _minSide;
    final imageRect = Rect.fromLTWH(
      _origin.dx - _center.dx * scale,
      _origin.dy - _center.dy * scale,
      image.width * scale,
      image.height * scale,
    );
    // L'image reste dans la zone visible, coins arrondis.
    final visible = imageRect.intersect((Offset.zero & size).deflate(16));
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onScaleStart: _onScaleStart,
      onScaleUpdate: _onScaleUpdate,
      child: ClipRRect(
        clipper: _RoundedRectClipper(visible),
        child: CustomPaint(
          foregroundPainter: _CropMask(
            square: Rect.fromCenter(center: _origin, width: side, height: side),
            veil: Colors.black.withValues(alpha: 0.55),
            border: const Color(0xFFC8E6A8),
          ),
          child: Stack(
            children: [
              Positioned.fromRect(
                rect: imageRect,
                child: RawImage(image: image, fit: BoxFit.fill),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    return LeafBackground(
      corners: true,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Recadrer la photo')),
        body: image == null || _saving
            ? const Center(child: CircularProgressIndicator())
            : LayoutBuilder(
                builder: (context, constraints) =>
                    _editor(image, constraints.biggest),
              ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              onPressed: image == null || _saving ? null : () => _crop(image),
              child: const Text('Valider'),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundedRectClipper extends CustomClipper<RRect> {
  const _RoundedRectClipper(this.rect);

  final Rect rect;

  @override
  RRect getClip(Size size) =>
      RRect.fromRectAndRadius(rect, const Radius.circular(24));

  @override
  bool shouldReclip(_RoundedRectClipper oldClipper) => rect != oldClipper.rect;
}

/// Voile sur l'image hors du carré gardé, et contour du carré.
class _CropMask extends CustomPainter {
  const _CropMask({
    required this.square,
    required this.veil,
    required this.border,
  });

  final Rect square;
  final Color veil;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRect(square),
      Paint()..color = veil,
    );
    canvas.drawRect(
      square,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = border,
    );
  }

  @override
  bool shouldRepaint(_CropMask oldDelegate) =>
      square != oldDelegate.square ||
      veil != oldDelegate.veil ||
      border != oldDelegate.border;
}
