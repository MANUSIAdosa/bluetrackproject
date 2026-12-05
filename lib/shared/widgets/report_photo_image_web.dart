import 'package:flutter/material.dart';

import '../../core/utils/report_photo_preview_cache.dart';

/// Web version of [reportPhotoImage].
///
/// Picked photos arrive as a `blob:` object URL, while reports submitted in the
/// session also carry local file paths. Prefer the bytes kept at pick time;
/// then bundled assets; then the browser URL.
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
  return Image.network(
    path,
    fit: fit,
    cacheWidth: cacheWidth,
    frameBuilder: frameBuilder,
    errorBuilder: errorBuilder,
  );
}
