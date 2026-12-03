import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class HatianMark extends StatelessWidget {
  const HatianMark({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.forest,
        borderRadius: BorderRadius.circular(size * .34),
      ),
      child: Icon(
        Icons.call_split_rounded,
        color: AppColors.lime,
        size: size * .58,
      ),
    );
  }
}
