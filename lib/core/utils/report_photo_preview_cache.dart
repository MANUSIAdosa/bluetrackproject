import 'dart:typed_data';

/// In-memory bytes for photos picked during this session.
///
/// Web returns a `blob:` URL whose lifetime is not guaranteed across rebuilds
/// or reloads; keeping the picked bytes lets the preview render with
/// `Image.memory` instead of re-fetching a URL that may already be gone.
final Map<String, Uint8List> _previews = {};

void rememberReportPhotoPreview(String path, Uint8List bytes) {
  _previews[path] = bytes;
}

Uint8List? reportPhotoPreview(String path) => _previews[path];

void forgetReportPhotoPreview(String path) {
  _previews.remove(path);
}
