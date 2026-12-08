import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/aqentra_button.dart';
import '../../../core/widgets/hover_card.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/subject_pill.dart';
import '../../../models/resource_model.dart';

class ResourceCard extends StatelessWidget {
  final StudyResource resource;
  final VoidCallback? onDownload;

  const ResourceCard({
    super.key,
    required this.resource,
    this.onDownload,
  });

  IconData _getTypeIcon(String type) {
    switch (type.toLowerCase()) {
      case 'pdfs':
      case 'pdf':
        return Icons.picture_as_pdf_rounded;
      case 'slides':
        return Icons.slideshow_rounded;
      case 'notes':
      default:
        return Icons.article_rounded;
    }
  }

  Color _getTypeColor(String type) {
    switch (type.toLowerCase()) {
      case 'pdfs':
      case 'pdf':
        return AppColors.coral;
      case 'slides':
        return AppColors.amberDark;
      case 'notes':
      default:
        return AppColors.blurple;
    }
  }

  @override
  Widget build(BuildContext context) {
    final typeIcon = _getTypeIcon(resource.resourceType);
    final typeColor = _getTypeColor(resource.resourceType);

    return HoverCard(
      child: Container(
        decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(AppColors.cardRadius),
        border: Border.all(color: AppColors.slateLight.withValues(alpha: 0.8), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Type icon + Subject & Type Pills
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(typeIcon, color: typeColor, size: 20),
              ),
              const SizedBox(width: 10),
              SubjectPill(subject: resource.subject, showPrefixHash: true),
              const SizedBox(width: 8),
              StatusPill(
                label: resource.resourceType,
                color: typeColor,
                backgroundColor: typeColor.withValues(alpha: 0.1),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Resource Title
          Text(
            resource.title,
            style: AppTypography.titleMedium.copyWith(fontSize: 16, fontWeight: FontWeight.bold),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),

          // Uploader Info
          Text(
            'Uploaded by ${resource.uploaderName ?? "Campus Peer"}',
            style: AppTypography.bodySmall.copyWith(color: AppColors.slate),
          ),
          const SizedBox(height: 14),

          // Bottom Bar: Stats + Download Button
          Row(
            children: [
              Row(
                children: [
                  const Icon(Icons.download_rounded, size: 16, color: AppColors.slate),
                  const SizedBox(width: 4),
                  Text(
                    '${resource.downloadCount} downloads',
                    style: AppTypography.bodySmall.copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Row(
                children: [
                  const Icon(Icons.star_rounded, size: 16, color: AppColors.amber),
                  const SizedBox(width: 4),
                  Text(
                    resource.rating.toStringAsFixed(1),
                    style: AppTypography.bodySmall.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.obsidian,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              AqentraButton(
                key: Key('download_button_${resource.id}'),
                label: 'Download',
                icon: Icons.file_download_outlined,
                variant: ButtonVariant.secondary,
                isTactile: false,
                onPressed: onDownload,
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
}
