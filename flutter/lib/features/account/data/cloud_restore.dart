import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../legacy_import/data/bouga_database.dart';
import 'app_backup_envelope.dart';
import 'backup_settings.dart';

/// A local snapshot written just before a restore replaced anything.
class SafetySnapshot {
  const SafetySnapshot({
    required this.path,
    required this.createdAt,
    required this.linkCount,
    required this.categoryCount,
  });

  final String path;
  final DateTime createdAt;
  final int linkCount;
  final int categoryCount;
}

/// Shared restore execution for the settings section and the reinstall
/// offer: a local safety snapshot first, then the confirmed restore.
class CloudRestore {
  static const String snapshotPrefix = 'bouga-pre-restore-';

  static Future<Directory> _snapshotDirectory() async => Directory(
        '${(await getApplicationDocumentsDirectory()).path}/safety-snapshots',
      );

  static Future<void> writeSafetySnapshot(
    BougaDatabase database, {
    String? account,
  }) async {
    try {
      final legacy = await database.exportLegacyJson();
      final settings = await BougaBackupSettings.capture();
      final envelope = AppBackupEnvelope.build(
        legacyExportJson: legacy,
        settings: settings,
        account: account,
      );
      final dir = await _snapshotDirectory();
      await dir.create(recursive: true);
      final stamp = DateTime.now().millisecondsSinceEpoch;
      await File(
        '${dir.path}/$snapshotPrefix$stamp.json',
      ).writeAsString(envelope, flush: true);
      final snapshots = dir
          .listSync()
          .whereType<File>()
          .where((file) => file.path.contains(snapshotPrefix))
          .toList()
        ..sort((a, b) => b.path.compareTo(a.path));
      for (final stale in snapshots.skip(5)) {
        await stale.delete();
      }
    } catch (_) {
      // A missing snapshot must never block a user-confirmed restore.
    }
  }

  /// Newest first. Unreadable snapshots are skipped instead of failing the
  /// whole list, so one damaged file cannot hide the others.
  static Future<List<SafetySnapshot>> listSafetySnapshots() async {
    try {
      final dir = await _snapshotDirectory();
      if (!dir.existsSync()) return const <SafetySnapshot>[];
      final files = dir
          .listSync()
          .whereType<File>()
          .where((file) => file.path.contains(snapshotPrefix))
          .toList()
        ..sort((a, b) => b.path.compareTo(a.path));
      final snapshots = <SafetySnapshot>[];
      for (final file in files) {
        try {
          final backup = AppBackupEnvelope.parse(await file.readAsString());
          final name = file.uri.pathSegments.last;
          final stamp = int.tryParse(
            name.replaceFirst(snapshotPrefix, '').replaceFirst('.json', ''),
          );
          snapshots.add(
            SafetySnapshot(
              path: file.path,
              createdAt: stamp == null
                  ? file.statSync().modified
                  : DateTime.fromMillisecondsSinceEpoch(stamp),
              linkCount: backup.linkCount,
              categoryCount: backup.categoryCount,
            ),
          );
        } catch (_) {
          // A damaged snapshot is skipped; the rest still restore.
        }
      }
      return snapshots;
    } catch (_) {
      return const <SafetySnapshot>[];
    }
  }

  static Future<ImportReport> applySafetySnapshot(
    BougaDatabase database,
    SafetySnapshot snapshot,
  ) async {
    final backup = AppBackupEnvelope.parse(
      await File(snapshot.path).readAsString(),
    );
    return applyBackup(database, backup);
  }

  static Future<ImportReport> applyBackup(
    BougaDatabase database,
    AppBackup backup,
  ) async {
    // Local values the user already has win; the backup only fills empty
    // fields, so restoring an older backup cannot overwrite newer edits.
    final report = await database.importLegacyJson(
      AppBackupEnvelope.libraryImportPayload(backup),
      preserveLocalEdits: true,
    );
    final settings = backup.settings;
    if (settings != null) {
      await BougaBackupSettings.apply(settings);
    }
    return report;
  }
}
