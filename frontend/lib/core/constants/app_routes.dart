/// Chemins de navigation centralisés de Paroisse360.
abstract final class AppRoutes {
  static const String root = '/';
  static const String splash = '/splash';
  static const String login = '/login';
  static const String sessionCheck = '/session-check';
  static const String dashboard = '/dashboard';
  static const String success = '/success';

  // Module Membres
  static const String members = '/members';
  static const String memberCreate = '/members/create';

  static String memberDetail(int id) => '/members/$id';
  static String memberEdit(int id) => '/members/$id/edit';

  // Module Événements
  static const String events = '/events';
  static const String eventCreate = '/events/create';

  static String eventDetail(int id) => '/events/$id';
  static String eventEdit(int id) => '/events/$id/edit';
}
