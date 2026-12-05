import 'package:flutter/material.dart';
import 'package:avira_aviations/core/design_system/theme/app_colors.dart';

class AppAvatarButton extends StatelessWidget {
  final String imagePath;
  final VoidCallback onTap;
  final double size;
  final double borderWidth;
  final Color? borderColor;

  const AppAvatarButton({
    super.key,
    required this.imagePath,
    required this.onTap,
    this.size = 48,
    this.borderWidth = 2,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(size / 2),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: borderColor ?? AppColors.canvas.withValues(alpha: 0.2),
                width: borderWidth,
              ),
            ),
            child: CircleAvatar(
              radius: (size - borderWidth * 2) / 2,
              backgroundImage: AssetImage(imagePath),
            ),
          ),
        ),
      ),
    );
  }
}
