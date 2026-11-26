import 'package:flutter/material.dart';
import '../../core/theme/theme.dart';

/// Pill-shaped search bar with optional filter action button, styled with CoVaDeS tokens.
class CovadesSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onFilterTap;
  final bool hasActiveFilter;

  const CovadesSearchBar({
    super.key,
    required this.controller,
    this.hintText = 'Rechercher...',
    this.onChanged,
    this.onFilterTap,
    this.hasActiveFilter = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 48,
            decoration: AppDecorations.pillSearch(context),
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: Theme.of(context).textTheme.bodyLarge,
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: TextStyle(color: AppColors.getTextHintColor(context), fontSize: 14),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: AppColors.getTextSecondaryColor(context),
                  size: 20,
                ),
                suffixIcon: controller.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.close_rounded, size: 18, color: AppColors.getTextHintColor(context)),
                        onPressed: () {
                          controller.clear();
                          onChanged?.call('');
                        },
                      )
                    : null,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                filled: false,
                contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 12),
              ),
            ),
          ),
        ),
        if (onFilterTap != null) ...[
          const SizedBox(width: AppSpacing.sm),
          InkWell(
            onTap: onFilterTap,
            borderRadius: AppRadius.lgBorder,
            child: AnimatedContainer(
              duration: AppMotion.fast,
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: hasActiveFilter ? AppColors.primary : AppColors.getSurfaceColor(context),
                borderRadius: AppRadius.lgBorder,
                border: Border.all(
                  color: hasActiveFilter ? AppColors.primary : AppColors.getBorderColor(context),
                ),
                boxShadow: AppDecorations.subtleShadow(context),
              ),
              child: Icon(
                Icons.tune_rounded,
                color: hasActiveFilter ? AppColors.white : AppColors.getTextPrimaryColor(context),
                size: 20,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
