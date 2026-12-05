import 'package:flutter/material.dart';
import 'package:avira_aviations/core/design_system/design_system.dart';

class AviationAvatar extends StatelessWidget {
  final String? imageUrl;
  final String? fallbackText;
  final double size;
  final Color? backgroundColor;
  final Color? textColor;
  final VoidCallback? onTap;

  const AviationAvatar({
    super.key,
    this.imageUrl,
    this.fallbackText,
    this.size = 48,
    this.backgroundColor,
    this.textColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveBackgroundColor = backgroundColor ?? AppColors.brand;
    final initials = _getInitials(fallbackText);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(size / 2),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: effectiveBackgroundColor,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipOval(
          child: imageUrl != null && imageUrl!.isNotEmpty
              ? (imageUrl!.startsWith('http')
                    ? Image.network(
                        imageUrl!,
                        width: size,
                        height: size,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Center(
                            child: CircularProgressIndicator(
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded /
                                        loadingProgress.expectedTotalBytes!
                                  : null,
                              strokeWidth: 2,
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                Colors.white70,
                              ),
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) =>
                            _buildFallback(initials),
                      )
                    : Image.asset(
                        imageUrl!.startsWith('assets/')
                            ? imageUrl!
                            : 'assets/$imageUrl',
                        width: size,
                        height: size,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) =>
                            _buildFallback(initials),
                      ))
              : _buildFallback(initials),
        ),
      ),
    );
  }

  Widget _buildFallback(String initials) {
    return Center(
      child: initials.isNotEmpty
          ? Text(
              initials,
              style: AppTextStyles.h4.copyWith(
                color: textColor ?? Colors.white,
                fontSize: size * 0.4,
              ),
            )
          : Icon(
              Icons.person,
              color: textColor ?? Colors.white,
              size: size * 0.6,
            ),
    );
  }

  String _getInitials(String? text) {
    if (text == null || text.isEmpty) return '';
    final parts = text.trim().split(' ');
    if (parts.length == 1) {
      return parts[0].substring(0, parts[0].length >= 2 ? 2 : 1).toUpperCase();
    }
    return (parts[0][0] + parts[parts.length - 1][0]).toUpperCase();
  }
}
