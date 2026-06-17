import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import '../../../../core/database/app_database.dart';

class BackupRestorePage extends ConsumerStatefulWidget {
  const BackupRestorePage({super.key});

  @override
  ConsumerState<BackupRestorePage> createState() => _BackupRestorePageState();
}

class _BackupRestorePageState extends ConsumerState<BackupRestorePage> {
  bool _exporting = false;
  bool _importing = false;
  String? _lastResult;
  bool _lastResultWasError = false;

  // ---------------------------------------------------------------------------
  // Export
  // ---------------------------------------------------------------------------

  Future<void> _exportBackup() async {
    setState(() {
      _exporting = true;
      _lastResult = null;
    });

    try {
      final db = AppDatabase.instance;

      // Fetch all data
      final profiles = await db.profiles.db.query('profiles');
      final boards = await db.boards.db.query('boards');
      final symbols = await db.symbols.db.query('symbols');
      // QuickPhrasesDao uses a private _db field; all DAOs share the same
      // underlying Database instance, so we route through profiles.db.
      final quickPhrases = await db.profiles.db.query('quick_phrases');

      final thirtyDaysAgo =
          DateTime.now().subtract(const Duration(days: 30)).millisecondsSinceEpoch;
      final events = await db.events.db.query(
        'usage_events',
        where: 'timestamp >= ?',
        whereArgs: [thirtyDaysAgo],
        orderBy: 'timestamp DESC',
      );

      final payload = {
        'version': 1,
        'exportedAt': DateTime.now().toIso8601String(),
        'profiles': profiles,
        'boards': boards,
        'symbols': symbols,
        'quickPhrases': quickPhrases,
        'events': events,
      };

      final jsonBytes = utf8.encode(jsonEncode(payload));

      // Build zip archive
      final archive = Archive();
      archive.addFile(
        ArchiveFile('altcomms_backup.json', jsonBytes.length, jsonBytes),
      );

      final timestamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .replaceAll('.', '-');
      final tmpDir = await getTemporaryDirectory();
      final zipPath = '${tmpDir.path}/altcomms_backup_$timestamp.zip';

      final zipBytes = ZipEncoder().encode(archive);
      await File(zipPath).writeAsBytes(zipBytes);

      await Share.shareXFiles(
        [XFile(zipPath)],
        subject: 'AltComms Backup',
      );

      if (mounted) {
        setState(() {
          _lastResult = 'Backup exported successfully.';
          _lastResultWasError = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup exported successfully.')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _lastResult = 'Export failed: $e';
          _lastResultWasError = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  // ---------------------------------------------------------------------------
  // Import
  // ---------------------------------------------------------------------------

  Future<void> _importBackup() async {
    setState(() {
      _importing = true;
      _lastResult = null;
    });

    try {
      // Pick a zip file
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['zip'],
      );

      if (result == null || result.files.single.path == null) {
        setState(() => _importing = false);
        return;
      }

      final zipPath = result.files.single.path!;
      final zipBytes = await File(zipPath).readAsBytes();

      // Decode the archive
      final archive = ZipDecoder().decodeBytes(zipBytes);
      final jsonEntry = archive.files.firstWhere(
        (f) => f.name == 'altcomms_backup.json',
        orElse: () => throw Exception(
          'Invalid backup file: altcomms_backup.json not found inside zip.',
        ),
      );

      final jsonString = utf8.decode(jsonEntry.content as List<int>);
      final Map<String, dynamic> payload =
          jsonDecode(jsonString) as Map<String, dynamic>;

      if ((payload['version'] as int?) != 1) {
        throw Exception(
          'Unsupported backup version: ${payload['version']}. '
          'Only version 1 is supported.',
        );
      }

      // Confirm with the user before wiping data
      if (!mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Replace all data?'),
          content: const Text(
            'This will replace all current profiles, boards, symbols, '
            'quick phrases, and events with the data from the backup. '
            'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Import'),
            ),
          ],
        ),
      );

      if (confirmed != true) {
        setState(() => _importing = false);
        return;
      }

      // Wipe all existing data
      final db = AppDatabase.instance;
      await db.deleteAll();

      // Re-insert from backup using raw database access
      final rawDb = db.profiles.db; // same underlying Database for all DAOs

      final profiles =
          (payload['profiles'] as List<dynamic>).cast<Map<String, dynamic>>();
      final boards =
          (payload['boards'] as List<dynamic>).cast<Map<String, dynamic>>();
      final symbols =
          (payload['symbols'] as List<dynamic>).cast<Map<String, dynamic>>();
      final quickPhrases =
          (payload['quickPhrases'] as List<dynamic>).cast<Map<String, dynamic>>();
      final events =
          (payload['events'] as List<dynamic>).cast<Map<String, dynamic>>();

      await rawDb.transaction((txn) async {
        for (final row in profiles) {
          await txn.insert(
            'profiles',
            row,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        for (final row in boards) {
          await txn.insert(
            'boards',
            row,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        for (final row in symbols) {
          await txn.insert(
            'symbols',
            row,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        for (final row in quickPhrases) {
          await txn.insert(
            'quick_phrases',
            row,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
        for (final row in events) {
          await txn.insert(
            'usage_events',
            row,
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      });

      if (mounted) {
        setState(() {
          _lastResult = 'Backup restored successfully.';
          _lastResultWasError = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup restored successfully.')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _lastResult = 'Import failed: $e';
          _lastResultWasError = true;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Backup & Restore'),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        children: [
          // Info card
          Card(
            color: colorScheme.primaryContainer,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: colorScheme.onPrimaryContainer,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Your backup includes all profiles, boards, symbols, and '
                      'phrases. Export regularly to keep your data safe.',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Export button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: _exporting || _importing ? null : _exportBackup,
              icon: _exporting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.upload_rounded),
              label: Text(_exporting ? 'Exporting…' : 'Export Backup'),
            ),
          ),

          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 16),

          // Import warning subtitle
          Text(
            'Warning: importing will replace all current data.',
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.error,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 10),

          // Import button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton.icon(
              onPressed: _importing || _exporting ? null : _importBackup,
              icon: _importing
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colorScheme.primary,
                      ),
                    )
                  : const Icon(Icons.download_rounded),
              label: Text(_importing ? 'Importing…' : 'Import Backup'),
            ),
          ),

          // Result banner
          if (_lastResult != null) ...[
            const SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(
                color: _lastResultWasError
                    ? colorScheme.errorContainer
                    : colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    _lastResultWasError
                        ? Icons.error_outline_rounded
                        : Icons.check_circle_outline_rounded,
                    color: _lastResultWasError
                        ? colorScheme.onErrorContainer
                        : colorScheme.onSecondaryContainer,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _lastResult!,
                      style: textTheme.bodyMedium?.copyWith(
                        color: _lastResultWasError
                            ? colorScheme.onErrorContainer
                            : colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 28),

          // What's included expansion tile
          ExpansionTile(
            leading: const Icon(Icons.inventory_2_outlined),
            title: const Text("What's included"),
            childrenPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _IncludedItem(
                icon: Icons.person_outline_rounded,
                label: 'Profiles',
                description: 'All user profiles and their settings.',
              ),
              _IncludedItem(
                icon: Icons.grid_view_rounded,
                label: 'Boards & Symbols',
                description:
                    'All communication boards and every symbol on them.',
              ),
              _IncludedItem(
                icon: Icons.chat_bubble_outline_rounded,
                label: 'Quick Phrases',
                description: 'All saved quick-access phrases.',
              ),
              _IncludedItem(
                icon: Icons.bar_chart_rounded,
                label: 'Recent usage events (last 30 days)',
                description:
                    'Symbol taps, board navigations, and session data '
                    'from the past 30 days.',
              ),
              const SizedBox(height: 8),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Helper widget
// ---------------------------------------------------------------------------

class _IncludedItem extends StatelessWidget {
  const _IncludedItem({
    required this.icon,
    required this.label,
    required this.description,
  });

  final IconData icon;
  final String label;
  final String description;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: textTheme.bodyMedium),
                Text(
                  description,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
