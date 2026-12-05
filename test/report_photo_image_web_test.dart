import 'dart:typed_data';

import 'package:blue_track/core/utils/report_photo_preview_cache.dart';
import 'package:blue_track/shared/widgets/report_photo_image_web.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('web photos load from the picker blob URL through the network', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: reportPhotoImage(
          path: 'blob:http://localhost/photo-1',
          errorBuilder: (context, error, stackTrace) =>
              const Text('gagal dimuat'),
        ),
      ),
    );

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<NetworkImage>());
    expect((image.image as NetworkImage).url, 'blob:http://localhost/photo-1');
  });

  test('picked bytes are preferred over the blob URL', () {
    rememberReportPhotoPreview(
      'blob:http://localhost/photo-2',
      Uint8List.fromList([1, 2, 3]),
    );

    final widget = reportPhotoImage(
      path: 'blob:http://localhost/photo-2',
      errorBuilder: (context, error, stackTrace) => const Text('gagal dimuat'),
    );

    expect(widget, isA<Image>());
    expect((widget as Image).image, isA<MemoryImage>());
    forgetReportPhotoPreview('blob:http://localhost/photo-2');
  });
}
