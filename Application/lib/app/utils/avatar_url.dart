/// Real uploaded photos only — ignore empty values and generated placeholders.
String? uploadedAvatarUrl(String? url) {
  if (url == null) {
    return null;
  }
  final trimmed = url.trim();
  if (trimmed.isEmpty || trimmed.contains('dicebear.com')) {
    return null;
  }
  return trimmed;
}

String? firstUploadedAvatar(Iterable<String?> urls) {
  for (final url in urls) {
    final uploaded = uploadedAvatarUrl(url);
    if (uploaded != null) {
      return uploaded;
    }
  }
  return null;
}
