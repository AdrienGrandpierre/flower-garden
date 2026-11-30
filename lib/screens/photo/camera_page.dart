import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/plant_photos.dart';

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
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: 1,
          child: FittedBox(
            fit: BoxFit.cover,
            // previewSize est donnée en paysage.
            child: SizedBox(
              width: size.height,
              height: size.width,
              child: CameraPreview(controller),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ready =
        _controller?.value.isInitialized == true && !_busy && !_failed;
    return Scaffold(
      appBar: AppBar(title: const Text('Prendre une photo')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: Center(child: _preview())),
            Padding(
              padding: const EdgeInsets.all(24),
              child: IconButton.filled(
                iconSize: 36,
                padding: const EdgeInsets.all(20),
                tooltip: 'Prendre la photo',
                onPressed: ready ? _takePicture : null,
                icon: const Icon(Icons.photo_camera),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
