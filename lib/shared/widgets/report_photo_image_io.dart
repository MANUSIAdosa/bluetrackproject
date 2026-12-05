import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/utils/report_photo_preview_cache.dart';

/// Builds the preview for one picked or bundled report photo.
///
/// Keep this helper's signature identical in both platform files so the
/// conditional export in `report_photo_image.dart` can swap them.
Widget reportPhotoImage({
  required String path,
  required ImageErrorWidgetBuilder errorBuilder,
  BoxFit fit = BoxFit.cover,
  int? cacheWidth,
  ImageFrameBuilder? frameBuilder,
}) {
  final bytes = reportPhotoPreview(path);
  if (bytes != null) {
    return Image.memory(
      bytes,
      fit: fit,
      cacheWidth: cacheWidth,
      frameBuilder: frameBuilder,
      errorBuilder: errorBuilder,
    );
  }
  if (path.startsWith('assets/')) {
    return Image.asset(
      path,
      fit: fit,
      cacheWidth: cacheWidth,
      frameBuilder: frameBuilder,
      errorBuilder: errorBuilder,
    );
  }
  return Image.file(
    File(path),
    fit: fit,
    cacheWidth: cacheWidth,
    frameBuilder: frameBuilder,
    errorBuilder: errorBuilder,
  );
}
