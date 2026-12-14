
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class FeatureCardData {
  final IconData icon;
  final String title;
  final String description;
  final Color color;

  const FeatureCardData({
    required this.icon,
    required this.title,
    required this.description,
    required this.color,
  });
}

class FeatureCard extends StatelessWidget {
  final FeatureCardData data;

  const FeatureCard({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(data.icon, color: data.color, size: 30),
          ),
          const SizedBox(height: 18),
          Text(
            data.title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            data.description,
            style: const TextStyle(
              height: 1.7,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
