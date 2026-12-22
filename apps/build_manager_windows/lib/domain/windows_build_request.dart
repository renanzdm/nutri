class WindowsBuildRequest {
  const WindowsBuildRequest({
    required this.repositoryUrl,
    required this.releaseRepositoryUrl,
    required this.branch,
    required this.flutterProjectPath,
    required this.versionName,
    required this.buildNumber,
    required this.publicKeyBase64,
    this.releaseNotes = '',
  });

  final String repositoryUrl;
  final String releaseRepositoryUrl;
  final String branch;
  final String flutterProjectPath;
  final String versionName;
  final String buildNumber;
  final String publicKeyBase64;
  final String releaseNotes;
}

class WindowsBuildResult {
  const WindowsBuildResult({
    required this.repositoryDirectory,
    required this.releaseDirectory,
    required this.artifactPath,
    required this.isInstaller,
  });

  final String repositoryDirectory;
  final String releaseDirectory;
  final String artifactPath;
  final bool isInstaller;
}
