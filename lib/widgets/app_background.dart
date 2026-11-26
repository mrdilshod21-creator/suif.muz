import 'dart:io';
import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_theme.dart';
import '../models/profile_model.dart';
import '../providers/app_providers.dart';

/// Ilova orqa fon qatlami: Template fonlar, Galereyadan rasm yoki Ambient Blur
class AppBackground extends ConsumerWidget {
  final Widget child;
  final String? ambientImageUrl;

  const AppBackground({
    super.key,
    required this.child,
    this.ambientImageUrl,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customPath = ref.watch(customBgPathProvider);
    final selectedTemplateId = ref.watch(selectedBgTemplateIdProvider);
    final ambientEnabled = ref.watch(ambientBlurProvider);
    final templatesAsync = ref.watch(backgroundTemplatesProvider);

    final templates = templatesAsync.valueOrNull ?? BackgroundTemplate.defaults;
    final template = templates.firstWhere(
      (t) => t.id == selectedTemplateId,
      orElse: () => BackgroundTemplate.defaults.first,
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Asosiy fon (Custom galereya rasmi yoki Template gradient)
        if (customPath != null && File(customPath).existsSync())
          Image.file(File(customPath), fit: BoxFit.cover)
        else
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: template.colors,
              ),
            ),
          ),

        // 2. Muqovaga mos Ambient Blur qatlami
        if (ambientEnabled && ambientImageUrl != null && ambientImageUrl!.isNotEmpty)
          Opacity(
            opacity: 0.25,
            child: CachedNetworkImage(
              imageUrl: ambientImageUrl!,
              fit: BoxFit.cover,
              errorWidget: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),

        // 3. Dark Emerald Glass xiralashtirish qatlami
        BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: Container(
            color: AppColors.scaffoldBg.withValues(alpha: 0.72),
          ),
        ),

        // 4. Asosiy kontent
        child,
      ],
    );
  }
}
