import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

/// Photos des plantes (JPEG carrés) dans le dossier de l'app. Seul le nom du
/// fichier est sauvegardé : le chemin du dossier change sur iOS.
class PlantPhotos {
  PlantPhotos._();

  /// Pas de fichiers locaux sur le web.
  static const supported = !kIsWeb;

  /// Côté maximal des photos, en pixels.
  static const _maxSide = 1080;

  static late final String _dir;

  static Future<void> init() async {
    if (!supported) return;
    final support = await getApplicationSupportDirectory();
    _dir = '${support.path}${Platform.pathSeparator}photos';
    await Directory(_dir).create(recursive: true);
  }

  static File file(String name) => File('$_dir${Platform.pathSeparator}$name');

  static Future<String> save(Uint8List jpeg) async {
    final name = '${DateTime.now().microsecondsSinceEpoch}.jpg';
    await file(name).writeAsBytes(jpeg);
    return name;
  }

  static Future<void> delete(String name) async {
    final photo = file(name);
    if (await photo.exists()) await photo.delete();
  }

  /// Découpe [square] (en pixels de [image]) et l'encode en JPEG.
  static Future<Uint8List> cropSquare(ui.Image image, ui.Rect square) async {
    final side = math.min(square.width.round(), _maxSide);
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawImageRect(
      image,
      square,
      ui.Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble()),
      ui.Paint()..filterQuality = ui.FilterQuality.medium,
    );
    final picture = recorder.endRecording();
    final cropped = await picture.toImage(side, side);
    picture.dispose();
    final pixels = await cropped.toByteData();
    cropped.dispose();
    return compute(_encodeJpg, (pixels!, side));
  }

  // Encodeur JPEG en Dart pur, lent : exécuté dans un isolate.
  static Uint8List _encodeJpg((ByteData, int) pixels) {
    final (bytes, side) = pixels;
    final image = img.Image.fromBytes(
      width: side,
      height: side,
      bytes: bytes.buffer,
      numChannels: 4,
    );
    return img.encodeJpg(image, quality: 85);
  }
}
