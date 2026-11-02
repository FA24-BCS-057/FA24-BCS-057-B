import 'package:flutter/material.dart';

import '../constants/atelier_palette.dart';
import '../models/manuscript_entity.dart';
import '../models/studio_entities.dart';
import '../utils/atelier_formatters.dart';

class EditorialManuscriptTile057 extends StatelessWidget {
  final ManuscriptEntity057 manuscript;
  final List<CollectionBox057> collections;
  final bool shelfGrid;
  final VoidCallback onOpen;
  final VoidCallback onFavorite;
  final VoidCallback onEdit;
  final VoidCallback onDuplicate;
  final VoidCallback onPageSnap;
  final VoidCallback onShare;
  final VoidCallback onInspect;
  final VoidCallback onRemove;

  const EditorialManuscriptTile057({
    super.key,
    required this.manuscript,
    required this.collections,
    this.shelfGrid = false,
    required this.onOpen,
    required this.onFavorite,
    required this.onEdit,
    required this.onDuplicate,
    required this.onPageSnap,
    required this.onShare,
    required this.onInspect,
    required this.onRemove,
  });

  String _collectionTitle() {
    for (final c in collections) {
      if (c.collectionKey == manuscript.collectionKey) return c.title;
    }
    return manuscript.categoryLabel;
  }

  @override
  Widget build(BuildContext context) {
    final evening = Theme.of(context).brightness == Brightness.dark;
    final bg = evening ? const Color(0xFF1E293B) : AtelierPalette057.pureWhiteCard;
    final stroke = evening ? const Color(0xFF334155) : AtelierPalette057.slateBorder;
    final ink = evening ? Colors.white : AtelierPalette057.darkSlateText;
    final subInk = evening ? Colors.white70 : AtelierPalette057.mutedSlateText;

    if (shelfGrid) {
      return InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: stroke),
            boxShadow: evening
                ? null
                : [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withOpacity(0.03),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AtelierPalette057.lightMintAccent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      manuscript.categoryLabel,
                      style: const TextStyle(
                        color: AtelierPalette057.emeraldPrimary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: onFavorite,
                    child: Icon(
                      manuscript.pinnedFavorite
                          ? Icons.bookmark_added_rounded
                          : Icons.bookmark_border_rounded,
                      color: manuscript.pinnedFavorite
                          ? AtelierPalette057.emeraldPrimary
                          : subInk,
                      size: 20,
                    ),
                  ),
                  _actionsMenu(subInk),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                manuscript.displayTitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: ink,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${manuscript.totalSheets} sheets • ${AtelierFormatters057.readableSize(manuscript.byteLength)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: subInk, fontSize: 11.5),
              ),
              const Spacer(),
              Row(
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      value: manuscript.completionRatio,
                      strokeWidth: 3,
                      backgroundColor: AtelierPalette057.lightMintAccent,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AtelierPalette057.emeraldPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Sheet ${manuscript.resumeSheet}/${manuscript.totalSheets}',
                      style: const TextStyle(
                        color: AtelierPalette057.tealSecondary,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '${manuscript.completionPercent}%',
                    style: TextStyle(color: subInk, fontSize: 11),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return InkWell(
      onTap: onOpen,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: stroke),
          boxShadow: evening
              ? null
              : [
                  BoxShadow(
                    color: const Color(0xFF0F172A).withOpacity(0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 60,
              decoration: BoxDecoration(
                color: AtelierPalette057.lightMintAccent,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AtelierPalette057.mintBorder),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    manuscript.cameraOrigin
                        ? Icons.document_scanner_outlined
                        : Icons.menu_book_rounded,
                    color: AtelierPalette057.emeraldPrimary,
                    size: 22,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${manuscript.totalSheets}p',
                    style: const TextStyle(
                      color: AtelierPalette057.tealSecondary,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          manuscript.displayTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: ink,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      if (manuscript.pinnedFavorite)
                        const Padding(
                          padding: EdgeInsets.only(left: 6),
                          child: Icon(
                            Icons.favorite_rounded,
                            color: AtelierPalette057.emeraldPrimary,
                            size: 16,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_collectionTitle()} • ${AtelierFormatters057.readableSize(manuscript.byteLength)} • ${AtelierFormatters057.calendarDate(manuscript.editedAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: subInk, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: AtelierPalette057.lightMintAccent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Sheet ${manuscript.resumeSheet} of ${manuscript.totalSheets}',
                          style: const TextStyle(
                            color: AtelierPalette057.emeraldPrimary,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: manuscript.completionRatio,
                            minHeight: 5,
                            backgroundColor: stroke,
                            valueColor: const AlwaysStoppedAnimation<Color>(
                              AtelierPalette057.emeraldPrimary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${manuscript.completionPercent}%',
                        style: TextStyle(
                          color: subInk,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            _actionsMenu(subInk),
          ],
        ),
      ),
    );
  }

  Widget _actionsMenu(Color iconCol) {
    return PopupMenuButton<String>(
      icon: Icon(Icons.more_horiz_rounded, color: iconCol),
      onSelected: (key) {
        switch (key) {
          case 'read':
            onOpen();
            break;
          case 'fav':
            onFavorite();
            break;
          case 'edit':
            onEdit();
            break;
          case 'copy':
            onDuplicate();
            break;
          case 'snap':
            onPageSnap();
            break;
          case 'share':
            onShare();
            break;
          case 'info':
            onInspect();
            break;
          case 'del':
            onRemove();
            break;
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 'read',
          child: Text('Continue Reading (Sheet ${manuscript.resumeSheet})'),
        ),
        PopupMenuItem(
          value: 'fav',
          child: Text(
            manuscript.pinnedFavorite
                ? 'Remove from Favorites'
                : 'Pin to Favorites',
          ),
        ),
        const PopupMenuItem(
          value: 'edit',
          child: Text('Rename & Assign Collection'),
        ),
        const PopupMenuItem(
          value: 'copy',
          child: Text('Duplicate Manuscript'),
        ),
        const PopupMenuItem(
          value: 'snap',
          child: Text('PageSnap (Export PNG/JPG)'),
        ),
        const PopupMenuItem(
          value: 'share',
          child: Text('Share PDF File'),
        ),
        const PopupMenuItem(
          value: 'info',
          child: Text('Manuscript Details'),
        ),
        const PopupMenuDivider(),
        const PopupMenuItem(
          value: 'del',
          child: Text(
            'Delete Manuscript',
            style: TextStyle(color: AtelierPalette057.coralDanger),
          ),
        ),
      ],
    );
  }
}
