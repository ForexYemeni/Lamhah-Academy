import 'package:flutter/material.dart';

import 'app_core.dart';

const academyLogoAsset = 'assets/images/lamhah_logo.jpg';

/// The official academy artwork used in the compact dashboard header.
class AcademyBrandMark extends StatelessWidget {
  const AcademyBrandMark({super.key, this.size = 38});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: LamhahColors.gold, width: 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        academyLogoAsset,
        fit: BoxFit.cover,
        filterQuality: FilterQuality.high,
        excludeFromSemantics: true,
      ),
    );
  }
}
