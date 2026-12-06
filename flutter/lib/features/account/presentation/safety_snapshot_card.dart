import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/bouga_tokens.dart';
import '../../legacy_import/data/bouga_database.dart';
import '../data/cloud_restore.dart';

/// Lists the local snapshots written before each restore and puts one back.
/// A snapshot restore follows the same rule as any restore: values already on
/// the device stay, and the snapshot fills what is missing or empty.
class SafetySnapshotCard extends StatefulWidget {
  const SafetySnapshotCard({
    super.key,
    required this.database,
    required this.onLibraryRestored,
  });

  final BougaDatabase database;
  final Future<void> Function() onLibraryRestored;

  @override
  State<SafetySnapshotCard> createState() => _SafetySnapshotCardState();
}

class _SafetySnapshotCardState extends State<SafetySnapshotCard> {
  List<SafetySnapshot> _snapshots = const <SafetySnapshot>[];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final snapshots = await CloudRestore.listSafetySnapshots();
    if (!mounted) return;
    setState(() => _snapshots = snapshots);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pick() async {
    if (_busy) return;
    setState(() => _busy = true);
    await _load();
    if (!mounted) return;
    setState(() => _busy = false);
    if (_snapshots.isEmpty) {
      _showMessage('مفيش نسخ أمان محلية لحد دلوقتي.');
      return;
    }
    final picked = await showDialog<SafetySnapshot>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('نسخ الأمان المحلية'),
        children: _snapshots
            .map(
              (snapshot) => SimpleDialogOption(
                onPressed: () => Navigator.pop(dialogContext, snapshot),
                child: Text(_describe(snapshot)),
              ),
            )
            .toList(),
      ),
    );
    if (picked == null || !mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('استعادة نسخة الأمان دي؟'),
        content: const Text(
          'هيتم إضافة الروابط الناقصة وتعبئة الحقول الفاضية بس. '
          'أي حاجة عندك دلوقتي هتفضل زي ما هي.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('استعادة'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _restore(picked);
  }

  Future<void> _restore(SafetySnapshot snapshot) async {
    setState(() => _busy = true);
    try {
      final report = await CloudRestore.applySafetySnapshot(
        widget.database,
        snapshot,
      );
      await widget.onLibraryRestored();
      if (!mounted) return;
      _showMessage(
        report.skippedAsDuplicate
            ? 'نفس البيانات موجودة بالفعل، مفيش حاجة اتكررت.'
            : 'تمت الاستعادة من نسخة الأمان: ${report.linkCount} رابط و${report.categoryCount} تصنيف.',
      );
    } catch (_) {
      _showMessage('تعذرت الاستعادة من نسخة الأمان، حاول تاني.');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        unawaited(_load());
      }
    }
  }

  String _describe(SafetySnapshot snapshot) {
    final created = snapshot.createdAt.toLocal();
    final date =
        '${created.year}-${created.month.toString().padLeft(2, '0')}-${created.day.toString().padLeft(2, '0')} '
        '${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}';
    return '$date • ${snapshot.linkCount} رابط و${snapshot.categoryCount} تصنيف';
  }

  @override
  Widget build(BuildContext context) {
    if (_snapshots.isEmpty) return const SizedBox.shrink();
    return Card(
      child: ListTile(
        leading: const Icon(Icons.restore, color: BougaColors.mint),
        title: const Text('نسخ الأمان المحلية'),
        subtitle: Text(
          '${_snapshots.length} نسخة اتحفظت قبل الاستعادة. تقدر ترجّع واحدة منها.',
        ),
        trailing: _busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(
                Icons.chevron_left,
                textDirection: TextDirection.ltr,
              ),
        onTap: _busy ? null : _pick,
      ),
    );
  }
}
