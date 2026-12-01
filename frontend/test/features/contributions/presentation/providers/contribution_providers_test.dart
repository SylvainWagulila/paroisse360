import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paroisse360/core/network/api_exception.dart';
import 'package:paroisse360/features/contributions/data/models/contribution_model.dart';
import 'package:paroisse360/features/contributions/data/repositories/contribution_repository_impl.dart';
import 'package:paroisse360/features/contributions/presentation/providers/contribution_providers.dart';

class _FakeContributionRepository implements ContributionRepository {
  Future<ContributionPage> Function(ContributionListParams params)? onList;
  Future<ContributionModel> Function(int id)? onShow;
  Future<ContributionModel> Function(Map<String, dynamic> data)? onCreate;
  Future<ContributionModel> Function(int id, Map<String, dynamic> data)?
      onUpdate;
  Future<ContributionModel> Function(int id, String reason)? onCancel;

  @override
  Future<ContributionPage> list(ContributionListParams params) async {
    if (onList != null) return onList!(params);
    return const ContributionPage(
      contributions: [],
      currentPage: 1,
      lastPage: 1,
      perPage: 15,
      total: 0,
    );
  }

  @override
  Future<ContributionModel> show(int id) async {
    if (onShow != null) return onShow!(id);
    throw const ApiException(message: 'Introuvable', statusCode: 404);
  }

  @override
  Future<ContributionModel> create(Map<String, dynamic> data) async {
    if (onCreate != null) return onCreate!(data);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<ContributionModel> update(int id, Map<String, dynamic> data) async {
    if (onUpdate != null) return onUpdate!(id, data);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<ContributionModel> cancel(int id, {required String reason}) async {
    if (onCancel != null) return onCancel!(id, reason);
    throw const ApiException(message: 'Non configuré');
  }
}

ContributionModel _sampleContribution({
  int id = 1,
  String status = ContributionStatus.active,
  String amount = '100.00',
}) {
  return ContributionModel(
    id: id,
    reference: 'CON-202612-00000$id',
    categoryId: 1,
    category: const ContributionCategory(id: 1, name: 'Dîme', slug: 'tithe'),
    currencyId: 1,
    currency: const ContributionCurrency(
      id: 1,
      code: 'USD',
      name: 'Dollar américain',
      symbol: r'$',
    ),
    amount: amount,
    contributedAt: '2026-12-01T10:00:00Z',
    paymentMethod: ContributionPaymentMethod.cash,
    status: status,
  );
}

void main() {
  group('ContributionListNotifier', () {
    test('charge la première page puis la page suivante via loadMore', () async {
      final repo = _FakeContributionRepository()
        ..onList = (params) async {
          if (params.page == 1) {
            return ContributionPage(
              contributions: [_sampleContribution(id: 1)],
              currentPage: 1,
              lastPage: 2,
              perPage: 1,
              total: 2,
            );
          }
          return ContributionPage(
            contributions: [_sampleContribution(id: 2)],
            currentPage: 2,
            lastPage: 2,
            perPage: 1,
            total: 2,
          );
        };

      final container = ProviderContainer(
        overrides: [contributionRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      container.read(contributionListProvider);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      var state = container.read(contributionListProvider);
      expect(state.isLoading, isFalse);
      expect(state.contributions, hasLength(1));
      expect(state.hasNextPage, isTrue);

      await container.read(contributionListProvider.notifier).loadMore();
      state = container.read(contributionListProvider);
      expect(state.contributions, hasLength(2));
      expect(state.hasNextPage, isFalse);
      expect(state.currentPage, 2);
    });

    test('replaceContribution retire un élément qui ne correspond plus au filtre', () async {
      final repo = _FakeContributionRepository()
        ..onList = (_) async => ContributionPage(
              contributions: [_sampleContribution(id: 1)],
              currentPage: 1,
              lastPage: 1,
              perPage: 15,
              total: 1,
            );

      final container = ProviderContainer(
        overrides: [contributionRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      await container
          .read(contributionListProvider.notifier)
          .applyParams(const ContributionListParams(status: 'active'));

      container.read(contributionListProvider.notifier).replaceContribution(
            _sampleContribution(id: 1, status: ContributionStatus.cancelled),
          );

      final state = container.read(contributionListProvider);
      expect(state.contributions, isEmpty);
      expect(state.total, 0);
    });
  });

  group('ContributionFormNotifier & ContributionActionNotifier', () {
    test('gère les erreurs 422 sur create', () async {
      final repo = _FakeContributionRepository()
        ..onCreate = (_) async {
          throw const ApiException(
            message: 'Validation échouée',
            statusCode: 422,
            validationErrors: {
              'amount': ['Le montant est invalide.'],
            },
          );
        };

      final container = ProviderContainer(
        overrides: [contributionRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final created =
          await container.read(contributionFormProvider.notifier).create({});
      expect(created, isNull);

      final state = container.read(contributionFormProvider);
      expect(state.isLoading, isFalse);
      expect(state.firstFieldError('amount'), 'Le montant est invalide.');
    });

    test('cancel retourne la contribution annulée', () async {
      final repo = _FakeContributionRepository()
        ..onCancel = (id, reason) async => _sampleContribution(
              id: id,
              status: ContributionStatus.cancelled,
            );

      final container = ProviderContainer(
        overrides: [contributionRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final result = await container
          .read(contributionActionProvider.notifier)
          .cancel(1, reason: 'Erreur');
      expect(result, isNotNull);
      expect(result!.isCancelled, isTrue);
    });
  });
}

