import 'package:flutter/material.dart';

String publicCatalogImageUrl(String reference, {String? baseUrl}) {
  final base =
      baseUrl ??
      const String.fromEnvironment(
        'API_BASE_URL',
        defaultValue: 'http://10.0.2.2:8080/api/v1',
      );
  if (reference.startsWith('/api/v1/catalog-images/')) {
    return Uri.parse(base).resolve(reference).toString();
  }
  return reference;
}

/// Public catalog photos never receive a customer session or private media URL.
class PublicProductImage extends StatelessWidget {
  const PublicProductImage(
    this.path, {
    super.key,
    this.fit,
    this.width,
    this.height,
    this.alignment = Alignment.center,
    this.errorBuilder,
  });
  final String path;
  final BoxFit? fit;
  final double? width, height;
  final AlignmentGeometry alignment;
  final ImageErrorWidgetBuilder? errorBuilder;
  @override
  Widget build(BuildContext context) {
    final url = publicCatalogImageUrl(path);
    final uri = Uri.tryParse(url);
    Widget fallback(BuildContext context, Object error, StackTrace? stack) =>
        errorBuilder?.call(context, error, stack) ??
        SizedBox(
          width: width,
          height: height,
          child: const Center(child: Icon(Icons.broken_image_outlined)),
        );
    if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
      return Image.network(
        url,
        fit: fit,
        width: width,
        height: height,
        alignment: alignment,
        errorBuilder: fallback,
      );
    }
    if (!path.startsWith('assets/')) {
      return fallback(context, StateError('Ảnh không công khai'), null);
    }
    return Image.asset(
      path,
      fit: fit,
      width: width,
      height: height,
      alignment: alignment,
      errorBuilder: fallback,
    );
  }
}
