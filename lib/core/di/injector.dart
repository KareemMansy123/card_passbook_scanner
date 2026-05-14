import 'package:get_it/get_it.dart';

import '../services/image_cropper_service.dart';
import '../services/image_preprocessor_service.dart';
import '../services/ocr_service.dart';
import '../storage/encryption_key_provider.dart';
import '../storage/scan_history_repository.dart' as storage;
import '../../features/card_scanner/data/datasources/card_ocr_datasource.dart';
import '../../features/card_scanner/data/repositories/card_scanner_repository_impl.dart';
import '../../features/card_scanner/domain/parsers/card_parser.dart';
import '../../features/card_scanner/domain/repositories/card_scanner_repository.dart';
import '../../features/card_scanner/domain/usecases/scan_card_usecase.dart';
import '../../features/card_scanner/domain/validators/luhn_validator.dart';
import '../../features/history/data/repositories/scan_history_repository_impl.dart';
import '../../features/history/domain/repositories/scan_history_repository_contract.dart';
import '../../features/history/domain/usecases/delete_scan.dart';
import '../../features/history/domain/usecases/get_scan_history.dart';
import '../../features/passbook_scanner/data/datasources/passbook_ocr_datasource.dart';
import '../../features/passbook_scanner/data/repositories/passbook_scanner_repository_impl.dart';
import '../../features/passbook_scanner/domain/parsers/passbook_parser.dart';
import '../../features/passbook_scanner/domain/repositories/passbook_scanner_repository.dart';
import '../../features/passbook_scanner/domain/usecases/scan_passbook_usecase.dart';

/// Service locator. Single bootstrap call from `main()`.
///
/// Layer-by-layer wiring:
///   core services            → singletons
///   data sources             → wrap core services
///   data repositories        → implement domain contracts
///   use-cases                → depend on domain abstractions only
///   presentation (BLoCs)     → resolved inside `BlocProvider` builders
final GetIt sl = GetIt.instance;

Future<void> configureDependencies() async {
  // ── Core ──────────────────────────────────────────────────────────────
  sl.registerLazySingleton<EncryptionKeyProvider>(() => EncryptionKeyProvider());
  sl.registerLazySingleton<OcrService>(() => MlKitOcrService());
  sl.registerLazySingleton<ImageCropperService>(
      () => const ImageCropperServiceImpl());
  sl.registerLazySingleton<ImagePreprocessorService>(
      () => const ImagePreprocessorServiceImpl());
  sl.registerLazySingleton<storage.ScanHistoryRepository>(
    () => storage.ScanHistoryRepository(keyProvider: sl<EncryptionKeyProvider>()),
  );

  // ── Domain pure logic (validator + parsers) ───────────────────────────
  sl.registerLazySingleton<LuhnValidator>(() => const LuhnValidator());
  sl.registerLazySingleton<CardParser>(
      () => CardParser(luhn: sl<LuhnValidator>()));
  sl.registerLazySingleton<PassbookParser>(() => const PassbookParser());

  // ── Data sources ──────────────────────────────────────────────────────
  sl.registerLazySingleton<CardOcrDataSource>(
      () => CardOcrDataSourceImpl(
            sl<OcrService>(),
            sl<ImagePreprocessorService>(),
          ));
  sl.registerLazySingleton<PassbookOcrDataSource>(
      () => PassbookOcrDataSourceImpl(
            sl<OcrService>(),
            sl<ImagePreprocessorService>(),
          ));

  // ── Repositories (data → domain) ──────────────────────────────────────
  sl.registerLazySingleton<CardScannerRepository>(
    () => CardScannerRepositoryImpl(
      ocrDataSource: sl<CardOcrDataSource>(),
      parser: sl<CardParser>(),
    ),
  );
  sl.registerLazySingleton<PassbookScannerRepository>(
    () => PassbookScannerRepositoryImpl(
      ocrDataSource: sl<PassbookOcrDataSource>(),
      parser: sl<PassbookParser>(),
    ),
  );
  sl.registerLazySingleton<ScanHistoryRepositoryContract>(
    () => ScanHistoryRepositoryImpl(sl<storage.ScanHistoryRepository>()),
  );

  // ── Use-cases ─────────────────────────────────────────────────────────
  sl.registerLazySingleton<ScanCardUseCase>(() => ScanCardUseCase(
        repository: sl<CardScannerRepository>(),
        history: sl<ScanHistoryRepositoryContract>(),
      ));
  sl.registerLazySingleton<ScanPassbookUseCase>(() => ScanPassbookUseCase(
        repository: sl<PassbookScannerRepository>(),
        history: sl<ScanHistoryRepositoryContract>(),
      ));
  sl.registerLazySingleton<GetScanHistoryUseCase>(
      () => GetScanHistoryUseCase(sl<ScanHistoryRepositoryContract>()));
  sl.registerLazySingleton<DeleteScanUseCase>(
      () => DeleteScanUseCase(sl<ScanHistoryRepositoryContract>()));

  // Eagerly initialise the encrypted Hive box so the first scan doesn't hitch.
  await sl<storage.ScanHistoryRepository>().init();
}
