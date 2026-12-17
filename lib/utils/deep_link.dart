/// Deep links of the form `narxoz://store/product/{id}`.
///
/// iOS and Android hand the link to Flutter, and Flutter pushes it to the
/// Navigator as a route name. Depending on the platform that name is the full
/// link or only its path, so all of these give product 7:
///
/// * `narxoz://store/product/7`
/// * `/store/product/7`
/// * `/product/7`
///
/// Returns null for anything else (for example `/` or `/product/abc`).
int? productIdFromLink(String? link) {
  if (link == null) return null;
  final uri = Uri.tryParse(link);
  if (uri == null) return null;
  if (uri.hasScheme && uri.scheme != 'narxoz') return null;

  final segments = [
    if (uri.host.isNotEmpty) uri.host,
    ...uri.pathSegments.where((s) => s.isNotEmpty),
  ];
  final i = segments.indexOf('product');
  if (i == -1 || i + 1 >= segments.length) return null;
  final id = int.tryParse(segments[i + 1]);
  return id != null && id > 0 ? id : null;
}
