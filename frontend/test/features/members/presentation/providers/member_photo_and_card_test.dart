import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paroisse360/core/network/api_exception.dart';
import 'package:paroisse360/core/theme/app_theme.dart';
import 'package:paroisse360/features/auth/data/models/auth_user.dart';
import 'package:paroisse360/features/auth/presentation/providers/auth_providers.dart';
import 'package:paroisse360/features/auth/presentation/state/auth_state.dart';
import 'package:paroisse360/features/members/data/datasources/member_remote_data_source.dart';
import 'package:paroisse360/features/members/data/models/member_card_model.dart';
import 'package:paroisse360/features/members/data/models/member_model.dart';
import 'package:paroisse360/features/members/data/repositories/member_repository_impl.dart';
import 'package:paroisse360/features/members/data/services/member_card_file_service.dart';
import 'package:paroisse360/features/members/data/services/member_photo_picker_service.dart';
import 'package:paroisse360/features/members/presentation/pages/member_detail_page.dart';
import 'package:paroisse360/features/members/presentation/providers/member_providers.dart';

import '../../../../helpers/auth_test_doubles.dart';

/// PNG 1x1 valide pour les tests d'affichage d'image en mémoire.
final Uint8List _validPngBytes = Uint8List.fromList(const [
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52,
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4,
  0x89, 0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41,
  0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00,
  0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, 0xAE,
  0x42, 0x60, 0x82,
]);

final Uint8List _validPdfBytes = Uint8List.fromList(
  utf8.encode('%PDF-1.4\n1 0 obj\n<<>>\nendobj\ntrailer\n<<>>\n%%EOF'),
);

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);

  @override
  void close({bool force = false}) {}
}

class _FakePickerService implements MemberPhotoPickerService {
  PickedMemberPhoto? result;
  Object? error;
  int callCount = 0;

  @override
  Future<PickedMemberPhoto?> pickFromGallery() async {
    callCount++;
    if (error != null) throw error!;
    return result;
  }
}

class _FakeCardFileService implements MemberCardFileService {
  SavedMemberCard? savedResult;
  Object? saveError;
  MemberCardFileActionResult openResult =
      const MemberCardFileActionResult.success();
  MemberCardFileActionResult shareResult =
      const MemberCardFileActionResult.success();
  int saveCalls = 0;
  int openCalls = 0;
  int shareCalls = 0;

  @override
  Future<SavedMemberCard> save(
    MemberCardDocument document, {
    required String fallbackFileName,
  }) async {
    saveCalls++;
    if (saveError != null) throw saveError!;
    return savedResult ??
        SavedMemberCard(
          path: '/tmp/${document.fileName}',
          fileName: document.fileName,
          sizeBytes: document.bytes.length,
        );
  }

  @override
  Future<MemberCardFileActionResult> open(SavedMemberCard file) async {
    openCalls++;
    return openResult;
  }

  @override
  Future<MemberCardFileActionResult> share(
    SavedMemberCard file, {
    required String memberName,
  }) async {
    shareCalls++;
    return shareResult;
  }
}

class _FakeMemberRepository implements MemberRepository {
  Future<MemberModel> Function(int id)? onShow;
  Future<Uint8List> Function(int id)? onFetchPhotoBytes;
  Future<MemberModel> Function(int id, String filePath, String fileName)?
      onUploadPhoto;
  Future<MemberModel> Function(int id)? onDeletePhoto;
  Future<MemberCardDocument> Function(int id, String fallbackFileName)?
      onDownloadCardPdf;

  int photoFetchCount = 0;

  @override
  Future<MemberPage> list(MemberListParams params) async => const MemberPage(
        members: [],
        currentPage: 1,
        lastPage: 1,
        total: 0,
        perPage: 20,
      );

  @override
  Future<MemberModel> show(int id) async => onShow!(id);

  @override
  Future<MemberModel> create(Map<String, dynamic> data) async =>
      throw UnimplementedError();

  @override
  Future<MemberModel> update(int id, Map<String, dynamic> data) async =>
      throw UnimplementedError();

  @override
  Future<MemberModel> archive(int id, {String? reason}) async =>
      throw UnimplementedError();

  @override
  Future<MemberModel> restore(int id) async => throw UnimplementedError();

  @override
  Future<Uint8List> fetchPhotoBytes(int id) async {
    photoFetchCount++;
    if (onFetchPhotoBytes != null) return onFetchPhotoBytes!(id);
    return _validPngBytes;
  }

  @override
  Future<MemberModel> uploadPhoto(
    int id, {
    required String filePath,
    required String fileName,
  }) async {
    if (onUploadPhoto != null) return onUploadPhoto!(id, filePath, fileName);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<MemberModel> deletePhoto(int id) async {
    if (onDeletePhoto != null) return onDeletePhoto!(id);
    throw const ApiException(message: 'Non configuré');
  }

  @override
  Future<MemberCardDocument> downloadCardPdf(
    int id, {
    required String fallbackFileName,
  }) async {
    if (onDownloadCardPdf != null) {
      return onDownloadCardPdf!(id, fallbackFileName);
    }
    throw const ApiException(message: 'Non configuré');
  }
}

MemberModel _member({
  int id = 10,
  String status = 'active',
  bool hasPhoto = false,
}) =>
    MemberModel(
      id: id,
      memberNumber: 'MEM-000010',
      lastName: 'KABONGO',
      firstName: 'Pierre',
      fullName: 'KABONGO Pierre',
      status: status,
      hasPhoto: hasPhoto,
      photoUrl: hasPhoto ? '/api/v1/members/$id/photo' : null,
      createdAt: '2026-01-01T10:00:00Z',
    );

const _editorUser = AuthUser(
  id: 1,
  name: 'Secrétaire',
  email: 'sec@paroisse.cd',
  isActive: true,
  roles: ['secretaire'],
  permissions: ['members.view', 'members.update'],
);

const _viewerUser = AuthUser(
  id: 2,
  name: 'Lecteur',
  email: 'view@paroisse.cd',
  isActive: true,
  roles: ['tresorier'],
  permissions: ['members.view'],
);

void main() {
  group('MemberModel photo fields', () {
    test('parse has_photo et photo_url depuis MemberResource', () {
      final model = MemberModel.fromJson({
        'id': 5,
        'member_number': 'MEM-000005',
        'last_name': 'MUKENDI',
        'first_name': 'Paul',
        'full_name': 'MUKENDI Paul',
        'status': 'active',
        'has_photo': true,
        'photo_url': '/api/v1/members/5/photo',
      });

      expect(model.hasPhoto, isTrue);
      expect(model.photoUrl, '/api/v1/members/5/photo');
    });

    test('par défaut has_photo est false et photo_url null', () {
      final model = MemberModel.fromJson({
        'id': 5,
        'member_number': 'MEM-000005',
        'last_name': 'MUKENDI',
        'first_name': 'Paul',
        'status': 'active',
      });

      expect(model.hasPhoto, isFalse);
      expect(model.photoUrl, isNull);
    });
  });

  group('MemberRemoteDataSource photo & card PDF', () {
    test('fetchPhotoBytes retourne les octets pour une image valide', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'));
      dio.httpClientAdapter = _StubAdapter((options) async {
        expect(options.path, '/members/10/photo');
        return ResponseBody.fromBytes(
          _validPngBytes,
          200,
          headers: {
            Headers.contentTypeHeader: ['image/png'],
          },
        );
      });

      final ds = MemberRemoteDataSource(dio);
      final bytes = await ds.fetchPhotoBytes(10);
      expect(bytes, _validPngBytes);
    });

    test('fetchPhotoBytes lève ApiException sur 404 JSON', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'));
      dio.httpClientAdapter = _StubAdapter((_) async {
        return ResponseBody.fromString(
          jsonEncode({
            'success': false,
            'message': 'Aucune photo n\'est associée à ce fidèle.',
            'error_code': 'PHOTO_NOT_FOUND',
          }),
          404,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
          },
        );
      });

      final ds = MemberRemoteDataSource(dio);
      expect(
        () => ds.fetchPhotoBytes(10),
        throwsA(
          isA<ApiException>().having((e) => e.statusCode, 'statusCode', 404),
        ),
      );
    });

    test('downloadCardPdf valide la signature %PDF- et le nom de fichier', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'));
      dio.httpClientAdapter = _StubAdapter((options) async {
        expect(options.path, '/members/10/card/pdf');
        return ResponseBody.fromBytes(
          _validPdfBytes,
          200,
          headers: {
            Headers.contentTypeHeader: ['application/pdf'],
            'content-disposition': ['attachment; filename="carte-membre_MEM-000010.pdf"'],
          },
        );
      });

      final ds = MemberRemoteDataSource(dio);
      final doc = await ds.downloadCardPdf(
        10,
        fallbackFileName: 'carte-membre_fallback.pdf',
      );
      expect(doc.fileName, 'carte-membre_MEM-000010.pdf');
      expect(doc.bytes, _validPdfBytes);
    });

    test('downloadCardPdf rejette une réponse non-PDF', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'));
      dio.httpClientAdapter = _StubAdapter((_) async {
        return ResponseBody.fromString(
          'not a pdf',
          200,
          headers: {
            Headers.contentTypeHeader: ['text/html'],
          },
        );
      });

      final ds = MemberRemoteDataSource(dio);
      expect(
        () => ds.downloadCardPdf(10, fallbackFileName: 'carte.pdf'),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'INVALID_DOCUMENT'),
        ),
      );
    });
  });

  group('DeviceMemberCardFileService', () {
    test('enregistre un seul PDF et nettoie les anciens', () async {
      final tempDir = await Directory.systemTemp.createTemp('paroisse_card_test_');
      addTearDown(() => tempDir.delete(recursive: true));

      final service = DeviceMemberCardFileService(
        baseDirectoryProvider: () async => tempDir,
      );

      final first = await service.save(
        MemberCardDocument(
          bytes: _validPdfBytes,
          fileName: 'carte-1.pdf',
          contentType: 'application/pdf',
        ),
        fallbackFileName: 'carte-1.pdf',
      );
      expect(await File(first.path).exists(), isTrue);

      final second = await service.save(
        MemberCardDocument(
          bytes: _validPdfBytes,
          fileName: 'carte-2.pdf',
          contentType: 'application/pdf',
        ),
        fallbackFileName: 'carte-2.pdf',
      );
      expect(await File(second.path).exists(), isTrue);
      expect(await File(first.path).exists(), isFalse);
    });
  });

  group('MemberPhotoActionNotifier & MemberCardPdfNotifier', () {
    test('sélection puis annulation ne déclenche pas d\'upload', () async {
      final repo = _FakeMemberRepository();
      final picker = _FakePickerService()
        ..result = PickedMemberPhoto(
          filePath: '/tmp/photo.jpg',
          fileName: 'photo.jpg',
          bytes: _validPngBytes,
          sizeBytes: _validPngBytes.length,
        );

      final container = ProviderContainer(
        overrides: [
          memberRepositoryProvider.overrideWithValue(repo),
          memberPhotoPickerServiceProvider.overrideWithValue(picker),
        ],
      );
      addTearDown(container.dispose);

      await container
          .read(memberPhotoActionProvider(10).notifier)
          .pickFromGallery();

      expect(container.read(memberPhotoActionProvider(10)).hasPreview, isTrue);

      container.read(memberPhotoActionProvider(10).notifier).cancelPreview();
      expect(container.read(memberPhotoActionProvider(10)).hasPreview, isFalse);
    });

    test('uploadPreview envoie la photo et met à jour le détail', () async {
      final repo = _FakeMemberRepository()
        ..onShow = ((id) async => _member(id: id, hasPhoto: false))
        ..onUploadPhoto =
            ((id, path, name) async => _member(id: id, hasPhoto: true));
      final picker = _FakePickerService()
        ..result = PickedMemberPhoto(
          filePath: '/tmp/photo.png',
          fileName: 'photo.png',
          bytes: _validPngBytes,
          sizeBytes: _validPngBytes.length,
        );

      final container = ProviderContainer(
        overrides: [
          memberRepositoryProvider.overrideWithValue(repo),
          memberPhotoPickerServiceProvider.overrideWithValue(picker),
        ],
      );
      addTearDown(container.dispose);

      container.read(memberDetailProvider(10));
      await Future<void>.delayed(Duration.zero);

      final notifier = container.read(memberPhotoActionProvider(10).notifier);
      await notifier.pickFromGallery();
      final updated = await notifier.uploadPreview();

      expect(updated?.hasPhoto, isTrue);
      expect(
        container.read(memberDetailProvider(10)).value?.hasPhoto,
        isTrue,
      );
      expect(container.read(memberPhotoActionProvider(10)).hasPreview, isFalse);
    });

    test('generate PDF gère succès et erreur espace disque', () async {
      final repo = _FakeMemberRepository()
        ..onDownloadCardPdf = (id, fallback) async => MemberCardDocument(
              bytes: _validPdfBytes,
              fileName: 'carte-membre_MEM-000010.pdf',
              contentType: 'application/pdf',
            );
      final fileService = _FakeCardFileService();

      final container = ProviderContainer(
        overrides: [
          memberRepositoryProvider.overrideWithValue(repo),
          memberCardFileServiceProvider.overrideWithValue(fileService),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(memberCardPdfProvider(10).notifier);
      final saved = await notifier.generate(memberNumber: 'MEM-000010');

      expect(saved?.fileName, 'carte-membre_MEM-000010.pdf');
      expect(fileService.saveCalls, 1);

      await notifier.openCard();
      await notifier.shareCard(memberName: 'KABONGO Pierre');
      expect(fileService.openCalls, 1);
      expect(fileService.shareCalls, 1);

      fileService.saveError = const FileSystemException('No space left');
      final failed = await notifier.generate(memberNumber: 'MEM-000010');
      expect(failed, isNull);
      expect(
        container.read(memberCardPdfProvider(10)).error,
        contains('espace de stockage'),
      );
    });
  });

  group('MemberDetailPage photo & PDF UI', () {
    Widget buildApp({
      required AuthUser user,
      required _FakeMemberRepository repo,
      required _FakePickerService picker,
      required _FakeCardFileService fileService,
      required int memberId,
    }) {
      return ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => FixedAuthController(AuthState.authenticated(user)),
          ),
          memberRepositoryProvider.overrideWithValue(repo),
          memberPhotoPickerServiceProvider.overrideWithValue(picker),
          memberCardFileServiceProvider.overrideWithValue(fileService),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: MemberDetailPage(memberId: memberId),
        ),
      );
    }

    testWidgets('respecte les permissions photo et affiche le bouton carte PDF', (
      tester,
    ) async {
      final repo = _FakeMemberRepository()
        ..onShow = (id) async => _member(id: id, status: 'archived', hasPhoto: false);
      final picker = _FakePickerService();
      final fileService = _FakeCardFileService();

      await tester.pumpWidget(
        buildApp(
          user: _viewerUser,
          repo: repo,
          picker: picker,
          fileService: fileService,
          memberId: 10,
        ),
      );
      await tester.pumpAndSettle();

      // Sans members.update : pas de section gestion photo.
      expect(find.text('Ajouter une photo'), findsNothing);
      // Avec members.view : bouton carte PDF visible + note archivé.
      expect(find.text('Générer la carte de membre'), findsOneWidget);
      expect(find.textContaining('statut « Archivé »'), findsOneWidget);
    });

    testWidgets('affiche la prévisualisation photo et les actions PDF après génération', (
      tester,
    ) async {
      final repo = _FakeMemberRepository()
        ..onShow = ((id) async => _member(id: id, hasPhoto: true))
        ..onDownloadCardPdf = ((id, fallback) async => MemberCardDocument(
              bytes: _validPdfBytes,
              fileName: 'carte-membre_MEM-000010.pdf',
              contentType: 'application/pdf',
            ));
      final picker = _FakePickerService()
        ..result = PickedMemberPhoto(
          filePath: '/tmp/new.png',
          fileName: 'new.png',
          bytes: _validPngBytes,
          sizeBytes: _validPngBytes.length,
        );
      final fileService = _FakeCardFileService();

      await tester.pumpWidget(
        buildApp(
          user: _editorUser,
          repo: repo,
          picker: picker,
          fileService: fileService,
          memberId: 10,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Remplacer la photo'), findsOneWidget);
      expect(find.text('Supprimer'), findsOneWidget);

      await tester.tap(find.text('Remplacer la photo'));
      await tester.pumpAndSettle();

      expect(find.text('Aperçu avant envoi'), findsOneWidget);
      expect(find.text('Enregistrer'), findsOneWidget);

      await tester.tap(find.text('Annuler'));
      await tester.pumpAndSettle();
      expect(find.text('Aperçu avant envoi'), findsNothing);

      final generateBtn = find.text('Générer la carte de membre');
      await tester.ensureVisible(generateBtn);
      await tester.tap(generateBtn);
      await tester.pumpAndSettle();

      expect(find.text('Ouvrir'), findsOneWidget);
      expect(find.text('Partager / Enregistrer'), findsOneWidget);
    });
  });
}

