import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paroisse360/core/constants/app_routes.dart';
import 'package:paroisse360/core/network/api_exception.dart';
import 'package:paroisse360/core/theme/app_theme.dart';
import 'package:paroisse360/features/auth/data/models/auth_user.dart';
import 'package:paroisse360/features/auth/presentation/providers/auth_providers.dart';
import 'package:paroisse360/features/auth/presentation/state/auth_state.dart';
import 'package:paroisse360/features/events/data/models/event_model.dart';
import 'package:paroisse360/features/events/data/repositories/event_repository_impl.dart';
import 'package:paroisse360/features/events/presentation/pages/event_detail_page.dart';
import 'package:paroisse360/features/events/presentation/pages/event_form_pages.dart';
import 'package:paroisse360/features/events/presentation/pages/event_list_page.dart';
import 'package:paroisse360/features/events/presentation/providers/event_providers.dart';
import 'package:paroisse360/shared/widgets/paroisse_success_screen.dart';

import '../../../../helpers/auth_test_doubles.dart';

class _WidgetFakeEventRepository implements EventRepository {
  Future<EventPage> Function(EventListParams params)? onList;
  Future<EventModel> Function(int id)? onShow;
  Future<EventModel> Function(Map<String, dynamic> data)? onCreate;
  Future<EventModel> Function(int id, Map<String, dynamic> data)? onUpdate;
  Future<EventModel> Function(int id, String? reason)? onCancel;

  @override
  Future<EventPage> list(EventListParams params) async {
    if (onList != null) return onList!(params);
    return const EventPage(
      events: [],
      currentPage: 1,
      lastPage: 1,
      total: 0,
      perPage: 15,
    );
  }

  @override
  Future<EventModel> show(int id) async {
    if (onShow != null) return onShow!(id);
    throw const ApiException(message: 'Introuvable', statusCode: 404);
  }

  @override
  Future<EventModel> create(Map<String, dynamic> data) async {
    if (onCreate != null) return onCreate!(data);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<EventModel> update(int id, Map<String, dynamic> data) async {
    if (onUpdate != null) return onUpdate!(id, data);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<EventModel> cancel(int id, {String? reason}) async {
    if (onCancel != null) return onCancel!(id, reason);
    throw const ApiException(message: 'Non configuré');
  }
}

const _fullEventUser = AuthUser(
  id: 1,
  name: 'Admin Paroisse',
  email: 'admin@paroisse.cd',
  isActive: true,
  roles: ['admin_paroisse'],
  permissions: [
    'events.view',
    'events.create',
    'events.update',
    'events.cancel',
  ],
);

const _readOnlyEventUser = AuthUser(
  id: 2,
  name: 'Lecteur',
  email: 'lecteur@paroisse.cd',
  isActive: true,
  roles: ['secretaire'],
  permissions: ['events.view'],
);

const _noEventPermissionUser = AuthUser(
  id: 3,
  name: 'Sans accès',
  email: 'noaccess@paroisse.cd',
  isActive: true,
  roles: ['autre'],
  permissions: [],
);

EventModel _sampleEvent({
  int id = 1,
  String title = 'Retraite de l\'Avent',
  String status = EventStatus.planned,
}) {
  return EventModel(
    id: id,
    title: title,
    description: 'Description de test',
    type: 'worship',
    startsAt: '2026-12-15T09:00:00Z',
    location: 'Chapelle Saint-Joseph',
    status: status,
    managerId: 1,
    manager: const EventManager(id: 1, name: 'Admin Paroisse'),
  );
}

Widget _buildTestApp({
  required Widget home,
  required _WidgetFakeEventRepository repo,
  AuthUser user = _fullEventUser,
  String initialLocation = AppRoutes.events,
}) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: AppRoutes.dashboard,
        builder: (_, _) => const Scaffold(body: Text('Dashboard')),
      ),
      GoRoute(
        path: AppRoutes.events,
        builder: (_, _) => home is EventListPage ? home : const EventListPage(),
      ),
      GoRoute(
        path: AppRoutes.eventCreate,
        builder: (_, _) =>
            home is EventCreatePage ? home : const EventCreatePage(),
      ),
      GoRoute(
        path: '/events/:id',
        builder: (_, state) {
          final id = int.parse(state.pathParameters['id']!);
          return home is EventDetailPage
              ? home
              : EventDetailPage(eventId: id);
        },
      ),
      GoRoute(
        path: '/events/:id/edit',
        builder: (_, state) {
          final id = int.parse(state.pathParameters['id']!);
          return home is EventEditPage ? home : EventEditPage(eventId: id);
        },
      ),
      GoRoute(
        path: AppRoutes.success,
        builder: (context, state) {
          final args = state.extra! as ParoisseSuccessArgs;
          return ParoisseSuccessScreen(
            title: args.title,
            message: args.message,
            icon: args.icon,
            accentColor: args.accentColor,
            animate: false,
            details: args.details,
            primaryActionLabel: args.primaryActionLabel,
            onPrimaryAction: () => args.onPrimaryAction(context),
            secondaryActionLabel: args.secondaryActionLabel,
            onSecondaryAction: args.onSecondaryAction != null
                ? () => args.onSecondaryAction!(context)
                : null,
          );
        },
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      authControllerProvider.overrideWith(
        () => FixedAuthController(AuthState.authenticated(user)),
      ),
      eventRepositoryProvider.overrideWithValue(repo),
    ],
    child: MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
    ),
  );
}

void main() {
  group('EventListPage', () {
    testWidgets('affiche la liste des événements et le bouton de création', (
      tester,
    ) async {
      final repo = _WidgetFakeEventRepository()
        ..onList = (_) async => EventPage(
              events: [_sampleEvent()],
              currentPage: 1,
              lastPage: 1,
              total: 1,
              perPage: 15,
            );

      await tester.pumpWidget(
        _buildTestApp(
          home: const EventListPage(),
          repo: repo,
          initialLocation: AppRoutes.events,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Retraite de l\'Avent'), findsOneWidget);
      expect(find.text('1 événement'), findsOneWidget);
      expect(find.text('Nouvel événement'), findsOneWidget);
    });

    testWidgets('masque le bouton de création sans events.create', (
      tester,
    ) async {
      final repo = _WidgetFakeEventRepository()
        ..onList = (_) async => const EventPage(
              events: [],
              currentPage: 1,
              lastPage: 1,
              total: 0,
              perPage: 15,
            );

      await tester.pumpWidget(
        _buildTestApp(
          home: const EventListPage(),
          repo: repo,
          user: _readOnlyEventUser,
          initialLocation: AppRoutes.events,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Aucun événement enregistré.'), findsOneWidget);
      expect(find.text('Nouvel événement'), findsNothing);
    });

    testWidgets('affiche accès non autorisé sans events.view', (tester) async {
      final repo = _WidgetFakeEventRepository();

      await tester.pumpWidget(
        _buildTestApp(
          home: const EventListPage(),
          repo: repo,
          user: _noEventPermissionUser,
          initialLocation: AppRoutes.events,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Accès non autorisé'), findsOneWidget);
    });

    testWidgets('affiche l\'état d\'erreur et permet de réessayer', (
      tester,
    ) async {
      var attempts = 0;
      final repo = _WidgetFakeEventRepository()
        ..onList = (_) async {
          attempts++;
          if (attempts == 1) {
            throw const ApiException(
              message: 'Erreur serveur',
              statusCode: 500,
            );
          }
          return EventPage(
            events: [_sampleEvent()],
            currentPage: 1,
            lastPage: 1,
            total: 1,
            perPage: 15,
          );
        };

      await tester.pumpWidget(
        _buildTestApp(
          home: const EventListPage(),
          repo: repo,
          initialLocation: AppRoutes.events,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Erreur serveur'), findsOneWidget);
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();

      expect(find.text('Retraite de l\'Avent'), findsOneWidget);
    });
  });

  group('EventDetailPage', () {
    testWidgets('affiche les détails et conditionne les actions aux permissions',
        (tester) async {
      final repo = _WidgetFakeEventRepository()
        ..onShow = (_) async => _sampleEvent();

      await tester.pumpWidget(
        _buildTestApp(
          home: const EventDetailPage(eventId: 1),
          repo: repo,
          user: _readOnlyEventUser,
          initialLocation: AppRoutes.eventDetail(1),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Retraite de l\'Avent'), findsOneWidget);
      expect(find.text('Chapelle Saint-Joseph'), findsOneWidget);
      expect(find.text('Modifier l\'événement'), findsNothing);
      expect(find.text('Annuler l\'événement'), findsNothing);
    });

    testWidgets('annulation réussie navigue vers ParoisseSuccessScreen', (
      tester,
    ) async {
      final repo = _WidgetFakeEventRepository();
      repo.onShow = (_) async => _sampleEvent();
      repo.onCancel = (id, reason) async =>
          _sampleEvent(id: id, status: EventStatus.cancelled);

      await tester.pumpWidget(
        _buildTestApp(
          home: const EventDetailPage(eventId: 1),
          repo: repo,
          initialLocation: AppRoutes.eventDetail(1),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Annuler l\'événement'));
      await tester.tap(find.text('Annuler l\'événement'));
      await tester.pumpAndSettle();

      expect(find.text('Annuler l\'événement ?'), findsOneWidget);
      await tester.tap(find.text('Confirmer l\'annulation'));
      await tester.pumpAndSettle();

      expect(find.text('Événement annulé'), findsOneWidget);
      expect(find.text('Retour aux événements'), findsOneWidget);
    });
  });

  group('EventCreatePage & EventEditPage', () {
    testWidgets('création valide navigue vers ParoisseSuccessScreen', (
      tester,
    ) async {
      final repo = _WidgetFakeEventRepository()
        ..onCreate = (data) async =>
            _sampleEvent(id: 42, title: data['title'] as String);

      await tester.pumpWidget(
        _buildTestApp(
          home: const EventCreatePage(),
          repo: repo,
          initialLocation: AppRoutes.eventCreate,
        ),
      );
      await tester.pumpAndSettle();

      // Soumission vide -> erreur de validation locale
      await tester.ensureVisible(find.text('Créer l\'événement'));
      await tester.tap(find.text('Créer l\'événement'));
      await tester.pumpAndSettle();
      expect(find.text('Le titre de l\'événement est requis.'), findsOneWidget);

      // Saisie d'un titre valide
      await tester.enterText(
        find.byType(TextFormField).first,
        'Messe d\'action de grâce',
      );
      await tester.ensureVisible(find.text('Créer l\'événement'));
      await tester.tap(find.text('Créer l\'événement'));
      await tester.pumpAndSettle();

      expect(find.text('Événement créé avec succès !'), findsOneWidget);
      expect(find.text('Voir l\'événement'), findsOneWidget);
      expect(find.text('Retour aux événements'), findsOneWidget);
    });

    testWidgets('modification valide navigue vers ParoisseSuccessScreen', (
      tester,
    ) async {
      final repo = _WidgetFakeEventRepository();
      repo.onShow = (_) async => _sampleEvent(id: 7, title: 'Ancien titre');
      repo.onUpdate = (id, data) async =>
          _sampleEvent(id: id, title: data['title'] as String);

      await tester.pumpWidget(
        _buildTestApp(
          home: const EventEditPage(eventId: 7),
          repo: repo,
          initialLocation: AppRoutes.eventEdit(7),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ancien titre'), findsOneWidget);

      await tester.enterText(
        find.byType(TextFormField).first,
        'Nouveau titre',
      );
      await tester.ensureVisible(find.text('Enregistrer les modifications'));
      await tester.tap(find.text('Enregistrer les modifications'));
      await tester.pumpAndSettle();

      expect(find.text('Modifications enregistrées !'), findsOneWidget);
    });

    testWidgets('événement annulé bloque la modification', (tester) async {
      final repo = _WidgetFakeEventRepository()
        ..onShow = (_) async =>
            _sampleEvent(id: 8, status: EventStatus.cancelled);

      await tester.pumpWidget(
        _buildTestApp(
          home: const EventEditPage(eventId: 8),
          repo: repo,
          initialLocation: AppRoutes.eventEdit(8),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Un événement annulé ne peut plus être modifié.'),
        findsOneWidget,
      );
    });
  });
}

