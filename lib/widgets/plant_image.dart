import 'package:flutter/material.dart';

import '../data/plant_photos.dart';
import '../theme.dart';

/// Illustration affichée quand une plante n'a pas de photo.
const placeholderPlant = ResizeImage(
  AssetImage('assets/images/placeholder_plant.png'),
  width: 600,
);

/// Photo carrée aux coins arrondis, sinon l'illustration par défaut.
class PlantImage extends StatelessWidget {
  const PlantImage({
    super.key,
    required this.photo,
    required this.size,
    this.radius = 20,
  });

  final String? photo;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final photo = this.photo;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: ColoredBox(
        color: AppColors.mint,
        child: Image(
          image: photo == null || !PlantPhotos.supported
              ? placeholderPlant
              : FileImage(PlantPhotos.file(photo)),
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Image(
            image: placeholderPlant,
            width: size,
            height: size,
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}
