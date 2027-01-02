/// Per-platform release artifact metadata from `version.json`.
class PlatformUpdateArtifact {
  const PlatformUpdateArtifact({this.downloadUrl, this.sha256, this.storeUrl});

  final String? downloadUrl;
  final String? sha256;
  final String? storeUrl;

  /// True only if [downloadUrl] is a well-formed HTTPS URL.
  bool get hasSecureDownloadUrl => isHttpsUrl(downloadUrl);

  /// True only if [storeUrl] is a well-formed HTTPS URL.
  bool get hasSecureStoreUrl => isHttpsUrl(storeUrl);

  static bool isHttpsUrl(String? raw) {
    if (raw == null || raw.trim().isEmpty) return false;
    final uri = Uri.tryParse(raw.trim());
    return uri != null &&
        uri.scheme.toLowerCase() == 'https' &&
        uri.host.isNotEmpty;
  }

  factory PlatformUpdateArtifact.fromJson(Map<String, Object?> json) {
    return PlatformUpdateArtifact(
      downloadUrl: json['download_url'] as String?,
      sha256: (json['sha256'] as String?)?.trim().toLowerCase(),
      storeUrl: json['store_url'] as String?,
    );
  }
}

/// Static, zero-tracking manifest fetched from `https://consistentlyapp.vercel.app/version.json`.
class UpdateManifest {
  const UpdateManifest({
    required this.latestVersion,
    required this.latestBuild,
    this.minSupportedBuild,
    required this.releaseNotes,
    required this.publishedAt,
    required this.platforms,
  });

  final String latestVersion;
  final int latestBuild;
  final int? minSupportedBuild;
  final List<String> releaseNotes;
  final String publishedAt;
  final Map<String, PlatformUpdateArtifact> platforms;

  PlatformUpdateArtifact? artifactForPlatform(String platformKey) {
    return platforms[platformKey.toLowerCase()];
  }

  factory UpdateManifest.fromJson(Map<String, Object?> json) {
    final latestVersion = json['latest_version'];
    final latestBuild = json['latest_build'];
    if (latestVersion is! String || latestVersion.trim().isEmpty) {
      throw const FormatException('Missing or invalid latest_version.');
    }
    if (latestBuild is! int || latestBuild < 1) {
      throw const FormatException('Missing or invalid latest_build.');
    }

    final rawNotes = json['release_notes'];
    final notes = rawNotes is List<dynamic>
        ? rawNotes.whereType<String>().toList(growable: false)
        : const <String>[];

    final rawPlatforms = json['platforms'];
    final platforms = <String, PlatformUpdateArtifact>{};
    if (rawPlatforms is Map<String, dynamic>) {
      for (final entry in rawPlatforms.entries) {
        final value = entry.value;
        if (value is Map<String, dynamic>) {
          platforms[entry.key.toLowerCase()] = PlatformUpdateArtifact.fromJson(
            value.cast<String, Object?>(),
          );
        }
      }
    }

    return UpdateManifest(
      latestVersion: latestVersion.trim(),
      latestBuild: latestBuild,
      minSupportedBuild: json['min_supported_build'] as int?,
      releaseNotes: notes,
      publishedAt: (json['published_at'] as String?) ?? '',
      platforms: platforms,
    );
  }
}
