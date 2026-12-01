import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/plant_photos.dart';
import '../../theme.dart';
import '../../widgets/leaf_background.dart';

/// Appareil photo carré : l'aperçu et la photo gardent le centre de l'image.
/// Renvoie la photo (JPEG) via `Navigator.pop`.
class CameraPage extends StatefulWidget {
  const CameraPage({super.key});

  /// Le plugin `camera` ne gère que les téléphones.
  static bool get supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  State<CameraPage> createState() => _CameraPageState();
}

class _CameraPageState extends State<CameraPage> {
  CameraController? _controller;
  bool _busy = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    // Portrait seulement : l'aperçu et la photo restent dans le même sens.
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    _start();
  }

  @override
  void dispose() {
    SystemChrome.setPreferredOrientations([]);
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    try {
      final cameras = await availableCameras();
      if (!mounted) return;
      if (cameras.isEmpty) throw CameraException('noCamera', null);
      final controller = CameraController(
        cameras.firstWhere(
          (camera) => camera.lensDirection == CameraLensDirection.back,
          orElse: () => cameras.first,
        ),
        ResolutionPreset.veryHigh,
        enableAudio: false,
      );
      _controller = controller;
      await controller.initialize();
      await controller.lockCaptureOrientation(DeviceOrientation.portraitUp);
      if (mounted) setState(() {});
    } on CameraException {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _takePicture() async {
    setState(() => _busy = true);
    try {
      final shot = await _controller!.takePicture();
      final image = await decodeImageFromList(await shot.readAsBytes());
      final side = math.min(image.width, image.height).toDouble();
      final photo = await PlantPhotos.cropSquare(
        image,
        Rect.fromCenter(
          center: Offset(image.width / 2, image.height / 2),
          width: side,
          height: side,
        ),
      );
      image.dispose();
      if (mounted) Navigator.pop(context, photo);
    } on CameraException {
      if (mounted) setState(() => _failed = true);
    }
  }

  Widget _preview() {
    final controller = _controller;
    if (_failed) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          "Appareil photo indisponible : vérifie les autorisations de l'app.",
          textAlign: TextAlign.center,
        ),
      );
    }
    if (controller == null || !controller.value.isInitialized || _busy) {
      return const CircularProgressIndicator();
    }
    final size = controller.value.previewSize!;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: AspectRatio(
          aspectRatio: 1,
          child: Stack(
            fit: StackFit.expand,
            children: [
              FittedBox(
                fit: BoxFit.cover,
                // previewSize est donnée en paysage.
                child: SizedBox(
                  width: size.height,
                  height: size.width,
                  child: CameraPreview(controller),
                ),
              ),
              const IgnorePointer(
                child: CustomPaint(painter: _ViewfinderCorners()),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ready =
        _controller?.value.isInitialized == true && !_busy && !_failed;
    return LeafBackground(
      corners: true,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: const Text('Prendre une photo')),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(child: Center(child: _preview())),
              Padding(
                padding: const EdgeInsets.all(32),
                child: _ShutterButton(onPressed: ready ? _takePicture : null),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bouton de déclenchement : disque vert forêt dans un anneau.
class _ShutterButton extends StatelessWidget {
  const _ShutterButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Prendre la photo',
      child: Opacity(
        opacity: onPressed == null ? 0.4 : 1,
        child: GestureDetector(
          onTap: onPressed,
          child: Container(
            width: 80,
            height: 80,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.forest, width: 3),
            ),
            child: const DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.forest,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Quatre coins blancs qui cadrent la zone photographiée.
class _ViewfinderCorners extends CustomPainter {
  const _ViewfinderCorners();

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 16.0;
    const arm = 28.0;
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final rect = Offset.zero & size;
    final box = rect.deflate(inset);
    for (final (corner, dx, dy) in [
      (box.topLeft, 1.0, 1.0),
      (box.topRight, -1.0, 1.0),
      (box.bottomLeft, 1.0, -1.0),
      (box.bottomRight, -1.0, -1.0),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(corner.dx + dx * arm, corner.dy)
          ..lineTo(corner.dx, corner.dy)
          ..lineTo(corner.dx, corner.dy + dy * arm),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_ViewfinderCorners oldDelegate) => false;
}
