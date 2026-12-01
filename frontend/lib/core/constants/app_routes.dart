/// Chemins de navigation centralisés de Paroisse360.
abstract final class AppRoutes {
  static const String root = '/';
  static const String splash = '/splash';
  static const String login = '/login';
  static const String sessionCheck = '/session-check';
  static const String dashboard = '/dashboard';

  // Module Membres
  static const String members = '/members';
  static const String memberCreate = '/members/create';

  static String memberDetail(int id) => '/members/$id';
  static String memberEdit(int id) => '/members/$id/edit';
}
