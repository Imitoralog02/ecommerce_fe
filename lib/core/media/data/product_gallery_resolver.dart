import 'bundled_product_images.dart';

/// Older API responses and saved snapshots only contain a cover (and sometimes
/// an empty image list). Fill those from the matching bundled product gallery.
List<String> resolveProductGallery(String? cover, List<dynamic>? images) =>
    List<String>.from(
      images != null && images.isNotEmpty
          ? images
          : bundledProductImages[cover] ?? const [],
    );
