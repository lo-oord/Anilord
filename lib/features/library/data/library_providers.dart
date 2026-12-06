import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_ce/hive.dart';

import 'package:anilord/core/session/session_providers.dart';
import 'package:anilord/features/library/data/hive_library_repository.dart';
import 'package:anilord/features/library/data/hive_watch_progress_repository.dart';
import 'package:anilord/features/library/domain/library_entry.dart';
import 'package:anilord/features/library/domain/library_repository.dart';
import 'package:anilord/features/library/domain/watch_progress.dart';

const String _libraryBoxName = 'library_entries';
const String _progressBoxName = 'watch_progress';

/// Opens the library boxes once; called while the splash finishes. A
/// storage failure never blocks the rest of the app.
Future<void> openLibraryStorage() async {
  try {
    if (!Hive.isBoxOpen(_libraryBoxName)) {
      await Hive.openBox<dynamic>(_libraryBoxName);
    }
    if (!Hive.isBoxOpen(_progressBoxName)) {
      await Hive.openBox<dynamic>(_progressBoxName);
    }
  } on Object {
    // The library reports the failure through its own states.
  }
}

final libraryRepositoryProvider = Provider<LibraryRepository>((ref) {
  // The device holds one account's data at a time: a scope change wipes it and
  // rebuilds every repository from the new scope.
  ref.watch(sessionScopeProvider);
  final HiveLibraryRepository repository = HiveLibraryRepository(
    Hive.box<dynamic>(_libraryBoxName),
  );
  ref.onDispose(repository.dispose);
  return repository;
});

final libraryEntriesProvider = StreamProvider<List<LibraryEntry>>((ref) {
  return ref.watch(libraryRepositoryProvider).watchAll();
});

final watchProgressRepositoryProvider = Provider<WatchProgressRepository>((
  ref,
) {
  ref.watch(sessionScopeProvider);
  final HiveWatchProgressRepository repository =
      HiveWatchProgressRepository(Hive.box<dynamic>(_progressBoxName));
  ref.onDispose(repository.dispose);
  return repository;
});

final watchProgressProvider = StreamProvider<List<WatchProgress>>((ref) {
  return ref.watch(watchProgressRepositoryProvider).watchAll();
});
