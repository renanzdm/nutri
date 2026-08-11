enum AppRoute {
  overview('/'),
  license('/license'),
  nutrition('/nutrition'),
  settings('/settings');

  const AppRoute(this.path);

  final String path;

  static AppRoute fromIndex(int index) => AppRoute.values[index];
}
