/// Chemins de navigation centralisés de Paroisse360.
abstract final class AppRoutes {
  static const String root = '/';
  static const String splash = '/splash';
  static const String login = '/login';
  static const String sessionCheck = '/session-check';
  static const String dashboard = '/dashboard';
  static const String finances = '/finances';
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

  // Module Contributions
  static const String contributions = '/contributions';
  static const String contributionCreate = '/contributions/create';

  static String contributionDetail(int id) => '/contributions/$id';
  static String contributionEdit(int id) => '/contributions/$id/edit';

  // Module Dépenses
  static const String expenses = '/expenses';
  static const String expenseCreate = '/expenses/create';

  static String expenseDetail(int id) => '/expenses/$id';
  static String expenseEdit(int id) => '/expenses/$id/edit';

  // Module Rapports financiers PDF
  static const String reports = '/reports';

  // Module Administration des utilisateurs
  static const String users = '/admin/users';
  static const String userCreate = '/admin/users/create';

  static String userDetail(int id) => '/admin/users/$id';
  static String userEdit(int id) => '/admin/users/$id/edit';
}
