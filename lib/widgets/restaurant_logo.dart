import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class RestaurantLogoWidget extends StatelessWidget {
  final String? logoBase64;
  final double size;
  final bool showBorder;

  const RestaurantLogoWidget({
    super.key,
    this.logoBase64,
    this.size = 40,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    if (logoBase64 != null && logoBase64!.isNotEmpty) {
      try {
        final Uint8List bytes = base64Decode(logoBase64!);
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: showBorder
                ? Border.all(color: AppTheme.goldLight, width: 1.8)
                : null,
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: ClipOval(
            child: Image.memory(
              bytes,
              fit: BoxFit.cover,
              width: size,
              height: size,
            ),
          ),
        );
      } catch (_) {
        // Fallback to innovative emblem if decode fails
      }
    }

    // Innovative custom emblem: Cloche + Growth Trend + Gold Ring
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [AppTheme.primary, AppTheme.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: showBorder
            ? Border.all(color: AppTheme.goldLight, width: 1.8)
            : null,
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 5,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(
            Icons.restaurant_menu_rounded,
            size: size * 0.52,
            color: AppTheme.goldLight.withValues(alpha: 0.92),
          ),
          Positioned(
            bottom: size * 0.14,
            right: size * 0.14,
            child: Container(
              padding: EdgeInsets.all(size * 0.05),
              decoration: const BoxDecoration(
                color: AppTheme.accent,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.trending_up_rounded,
                size: size * 0.22,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
