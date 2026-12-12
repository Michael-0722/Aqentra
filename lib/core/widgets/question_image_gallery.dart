import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Shared image gallery for Feed cards and Question Detail threads.
/// Supports base64 data URIs and network URLs, plus tap-to-zoom lightbox.
class QuestionImageGallery extends StatelessWidget {
  static final Map<String, Uint8List> _decodedCache = {};

  final List<String> imageUrls;
  final double singleImageHeight;
  final double multiImageHeight;

  const QuestionImageGallery({
    super.key,
    required this.imageUrls,
    this.singleImageHeight = 280,
    this.multiImageHeight = 180,
  });

  static Uint8List? decodeDataUri(String src) {
    if (!src.startsWith('data:image/') || !src.contains(',')) return null;
    final cached = _decodedCache[src];
    if (cached != null) return cached;
    try {
      final bytes = base64Decode(src.split(',').last);
      if (_decodedCache.length >= 40) {
        _decodedCache.remove(_decodedCache.keys.first);
      }
      _decodedCache[src] = bytes;
      return bytes;
    } catch (_) {
      return null;
    }
  }

  static Widget buildImageWidget(
    String src, {
    BoxFit fit = BoxFit.cover,
    double? width,
    double? height,
  }) {
    final bytes = decodeDataUri(src);
    if (bytes != null) {
      return Image.memory(
        bytes,
        width: width,
        height: height,
        fit: fit,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => _fallbackBox(width, height),
      );
    }
    if (src.startsWith('http://') || src.startsWith('https://')) {
      return Image.network(
        src,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => _fallbackBox(width, height),
      );
    }
    return _fallbackBox(width, height);
  }

  static Widget _fallbackBox(double? width, double? height) {
    return Container(
      width: width,
      height: height,
      color: AppColors.slateExtraLight,
      alignment: Alignment.center,
      child: const Icon(Icons.image_outlined, color: AppColors.slate, size: 28),
    );
  }

  static void openLightbox(
    BuildContext context,
    List<String> urls, {
    int initialIndex = 0,
  }) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.92),
      builder: (ctx) => _ZoomableImageLightbox(
        imageUrls: urls,
        initialIndex: initialIndex,
      ),
    );
  }

  void _openLightbox(BuildContext context, int initialIndex) {
    openLightbox(context, imageUrls, initialIndex: initialIndex);
  }

  @override
  Widget build(BuildContext context) {
    if (imageUrls.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.slateLight;

    if (imageUrls.length == 1) {
      return GestureDetector(
        key: const Key('question_image_tile_0'),
        onTap: () => _openLightbox(context, 0),
        child: Stack(
          children: [
            Container(
              width: double.infinity,
              height: singleImageHeight,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor),
              ),
              child: buildImageWidget(
                imageUrls.first,
                width: double.infinity,
                height: singleImageHeight,
                fit: BoxFit.cover,
              ),
            ),
            Positioned(
              right: 8,
              bottom: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.zoom_in_rounded, color: Colors.white, size: 14),
                    SizedBox(width: 3),
                    Text(
                      'Zoom',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Row(
      children: [
        for (int i = 0; i < imageUrls.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: GestureDetector(
              key: Key('question_image_tile_$i'),
              onTap: () => _openLightbox(context, i),
              child: Stack(
                children: [
                  Container(
                    height: multiImageHeight,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: borderColor),
                    ),
                    child: buildImageWidget(
                      imageUrls[i],
                      width: double.infinity,
                      height: multiImageHeight,
                      fit: BoxFit.cover,
                    ),
                  ),
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.zoom_in_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ZoomableImageLightbox extends StatefulWidget {
  final List<String> imageUrls;
  final int initialIndex;

  const _ZoomableImageLightbox({
    required this.imageUrls,
    required this.initialIndex,
  });

  @override
  State<_ZoomableImageLightbox> createState() => _ZoomableImageLightboxState();
}

class _ZoomableImageLightboxState extends State<_ZoomableImageLightbox> {
  late final PageController _pageController;
  late final TransformationController _transformController;
  late int _currentIndex;
  double _currentScale = 1.0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
    _transformController = TransformationController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _transformController.dispose();
    super.dispose();
  }

  void _setScale(double nextScale) {
    final clamped = nextScale.clamp(0.8, 5.0);
    setState(() {
      _currentScale = clamped;
      _transformController.value = Matrix4.identity()..scale(clamped);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.transparent,
      child: SafeArea(
        child: Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              itemCount: widget.imageUrls.length,
              onPageChanged: (idx) {
                setState(() {
                  _currentIndex = idx;
                  _currentScale = 1.0;
                  _transformController.value = Matrix4.identity();
                });
              },
              itemBuilder: (context, index) {
                return Center(
                  child: InteractiveViewer(
                    key: const Key('lightbox_interactive_viewer'),
                    transformationController: _transformController,
                    minScale: 0.8,
                    maxScale: 5.0,
                    onInteractionEnd: (_) {
                      setState(() {
                        _currentScale = _transformController.value.getMaxScaleOnAxis();
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: QuestionImageGallery.buildImageWidget(
                        widget.imageUrls[index],
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                );
              },
            ),
            // Top Controls
            Positioned(
              top: 12,
              left: 16,
              right: 16,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      widget.imageUrls.length > 1
                          ? '${_currentIndex + 1} / ${widget.imageUrls.length} • ${(_currentScale * 100).round()}%'
                          : '${(_currentScale * 100).round()}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _circleBtn(
                        key: const Key('lightbox_zoom_out_btn'),
                        icon: Icons.zoom_out_rounded,
                        tooltip: 'Zoom out',
                        onTap: () => _setScale(_currentScale - 0.5),
                      ),
                      const SizedBox(width: 8),
                      _circleBtn(
                        key: const Key('lightbox_zoom_reset_btn'),
                        icon: Icons.restart_alt_rounded,
                        tooltip: 'Reset zoom',
                        onTap: () => _setScale(1.0),
                      ),
                      const SizedBox(width: 8),
                      _circleBtn(
                        key: const Key('lightbox_zoom_in_btn'),
                        icon: Icons.zoom_in_rounded,
                        tooltip: 'Zoom in',
                        onTap: () => _setScale(_currentScale + 0.5),
                      ),
                      const SizedBox(width: 12),
                      _circleBtn(
                        key: const Key('lightbox_close_btn'),
                        icon: Icons.close_rounded,
                        tooltip: 'Close',
                        onTap: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circleBtn({
    Key? key,
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.black.withValues(alpha: 0.65),
      shape: const CircleBorder(),
      child: IconButton(
        key: key,
        tooltip: tooltip,
        icon: Icon(icon, color: Colors.white, size: 20),
        onPressed: onTap,
      ),
    );
  }
}
