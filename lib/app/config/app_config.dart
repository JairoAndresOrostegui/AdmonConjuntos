class AppConfig {
  const AppConfig._();

  /// Vacío: frontend general con selector. Con valor: frontend dedicado.
  static const communityId = String.fromEnvironment('COMMUNITY_ID');

  static bool get isDedicatedCommunity => communityId.isNotEmpty;
}
