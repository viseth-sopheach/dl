enum VideoPlatform {
  tiktok('TikTok'),
  youtube('YouTube'),
  facebook('Facebook'),
  instagram('Instagram'),
  directMedia('Direct link'),
  unknown('Unknown');

  const VideoPlatform(this.displayName);
  final String displayName;

  bool get isSocialPlatform =>
      this == tiktok || this == youtube || this == facebook || this == instagram;

  static VideoPlatform fromName(String? name) => VideoPlatform.values.firstWhere(
        (p) => p.name == name,
        orElse: () => VideoPlatform.unknown,
      );
}