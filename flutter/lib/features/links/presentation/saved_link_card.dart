import '../../../core/theme/bouga_motion.dart';
import 'package:material_ui/material_ui.dart';
import '../data/link_preview_service.dart';
import '../../../core/theme/bouga_tokens.dart';

class SavedLinkCard extends StatelessWidget {
  const SavedLinkCard(
      {super.key,
      required this.item,
      required this.onOpen,
      required this.onEdit,
      this.onSendToWaqt,
      this.previewService});
  final Map<String, Object?> item;
  final VoidCallback onOpen;
  final VoidCallback onEdit;

  /// Hands the note and the link to Waqt. Hidden when the card has no note.
  final VoidCallback? onSendToWaqt;
  final LinkPreviewService? previewService;
  static final _previews = LinkPreviewService();
  @override
  Widget build(BuildContext context) {
    final url = item['url']?.toString() ?? '';
    final manualTitle = item['title']?.toString().trim() ?? '';
    final note = item['note']?.toString().trim() ?? '';
    final host = Uri.tryParse(url)?.host ?? '';
    final video = host == 'youtube.com' ||
        host.endsWith('.youtube.com') ||
        host == 'youtu.be';
    return FutureBuilder<LinkPreview?>(
        future: (previewService ?? _previews).load(url),
        builder: (context, snapshot) {
          final title = manualTitle.isNotEmpty
              ? manualTitle
              : snapshot.data?.title ?? url;
          final image = snapshot.data?.image;
          final fallback = Container(
              color: BougaColors.mint.withValues(alpha: .12),
              child: Icon(video ? Icons.play_arrow_outlined : Icons.link,
                  color: BougaColors.mint, size: 30));
          return BougaPress(
              child: InkWell(
                  onTap: onOpen,
                  child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      decoration: const BoxDecoration(
                          border: Border(
                              bottom: BorderSide(color: BougaColors.outline))),
                      child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                                borderRadius: BorderRadius.circular(15),
                                child: SizedBox(
                                    width: 96,
                                    height: 65,
                                    child: image == null
                                        ? fallback
                                        : Image.network(image.toString(),
                                            fit: BoxFit.cover,
                                            errorBuilder: (_, __, ___) =>
                                                fallback))),
                            const SizedBox(width: 13),
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text(title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 6),
                                  Text(host,
                                      textDirection: TextDirection.ltr,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: BougaColors.muted,
                                          fontSize: 12)),
                                  if ((item['category']?.toString() ?? '')
                                      .isNotEmpty)
                                    Text(item['category'].toString(),
                                        style: const TextStyle(
                                            color: BougaColors.muted,
                                            fontSize: 12)),
                                  if (note.isNotEmpty) _noteBlock(note),
                                ])),
                            IconButton(
                                tooltip: 'تعديل الرابط',
                                onPressed: onEdit,
                                icon: const Icon(Icons.more_vert)),
                          ]))));
        });
  }

  Widget _noteBlock(String note) => Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 9),
      decoration: BoxDecoration(
          color: BougaColors.mint.withValues(alpha: .08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: BougaColors.mint.withValues(alpha: .28))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.edit_note, size: 17, color: BougaColors.mint),
          const SizedBox(width: 6),
          Expanded(
              child: Text(note,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, height: 1.5))),
        ]),
        if (onSendToWaqt != null)
          Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: BougaPress(
                      child: Material(
                          color: BougaColors.mint,
                          borderRadius: BorderRadius.circular(100),
                          child: InkWell(
                              onTap: onSendToWaqt,
                              borderRadius: BorderRadius.circular(100),
                              child: const Padding(
                                  padding: EdgeInsets.symmetric(
                                      horizontal: 13, vertical: 7),
                                  child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.send_rounded,
                                            size: 14,
                                            color: BougaColors.background),
                                        SizedBox(width: 6),
                                        Text('إرسال لوقت',
                                            style: TextStyle(
                                                color: BougaColors.background,
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.bold)),
                                      ]))))))),
      ]));
}
