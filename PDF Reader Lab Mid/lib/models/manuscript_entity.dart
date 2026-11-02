class ManuscriptEntity057 {
  final String uid;
  final String displayTitle;
  final String rawFilename;
  final String? localUri;
  final String? encodedPayload;
  final int byteLength;
  final int totalSheets;
  final int resumeSheet;
  final bool pinnedFavorite;
  final bool cameraOrigin;
  final String collectionKey;
  final String categoryLabel;
  final String summaryNote;
  final DateTime addedAt;
  final DateTime editedAt;
  final DateTime? viewedAt;

  const ManuscriptEntity057({
    required this.uid,
    required this.displayTitle,
    required this.rawFilename,
    this.localUri,
    this.encodedPayload,
    required this.byteLength,
    required this.totalSheets,
    this.resumeSheet = 1,
    this.pinnedFavorite = false,
    this.cameraOrigin = false,
    this.collectionKey = 'col_academic',
    this.categoryLabel = 'Academic',
    this.summaryNote = '',
    required this.addedAt,
    required this.editedAt,
    this.viewedAt,
  });

  double get completionRatio {
    if (totalSheets <= 0) return 0.0;
    return (resumeSheet.clamp(0, totalSheets)) / totalSheets;
  }

  int get completionPercent => (completionRatio * 100).round();

  ManuscriptEntity057 copyWith({
    String? uid,
    String? displayTitle,
    String? rawFilename,
    String? localUri,
    String? encodedPayload,
    int? byteLength,
    int? totalSheets,
    int? resumeSheet,
    bool? pinnedFavorite,
    bool? cameraOrigin,
    String? collectionKey,
    String? categoryLabel,
    String? summaryNote,
    DateTime? addedAt,
    DateTime? editedAt,
    DateTime? viewedAt,
  }) {
    return ManuscriptEntity057(
      uid: uid ?? this.uid,
      displayTitle: displayTitle ?? this.displayTitle,
      rawFilename: rawFilename ?? this.rawFilename,
      localUri: localUri ?? this.localUri,
      encodedPayload: encodedPayload ?? this.encodedPayload,
      byteLength: byteLength ?? this.byteLength,
      totalSheets: totalSheets ?? this.totalSheets,
      resumeSheet: resumeSheet ?? this.resumeSheet,
      pinnedFavorite: pinnedFavorite ?? this.pinnedFavorite,
      cameraOrigin: cameraOrigin ?? this.cameraOrigin,
      collectionKey: collectionKey ?? this.collectionKey,
      categoryLabel: categoryLabel ?? this.categoryLabel,
      summaryNote: summaryNote ?? this.summaryNote,
      addedAt: addedAt ?? this.addedAt,
      editedAt: editedAt ?? this.editedAt,
      viewedAt: viewedAt ?? this.viewedAt,
    );
  }

  Map<String, dynamic> toRow() => {
        'doc_uid': uid,
        'display_title': displayTitle,
        'raw_filename': rawFilename,
        'local_uri': localUri,
        'encoded_payload': encodedPayload,
        'byte_length': byteLength,
        'total_sheets': totalSheets,
        'resume_sheet': resumeSheet,
        'pinned_fav': pinnedFavorite ? 1 : 0,
        'camera_origin': cameraOrigin ? 1 : 0,
        'collection_key': collectionKey,
        'category_label': categoryLabel,
        'summary_note': summaryNote,
        'added_iso': addedAt.toIso8601String(),
        'edited_iso': editedAt.toIso8601String(),
        'viewed_iso': viewedAt?.toIso8601String(),
      };

  factory ManuscriptEntity057.fromRow(Map<String, dynamic> row) {
    return ManuscriptEntity057(
      uid: row['doc_uid'] as String,
      displayTitle: row['display_title'] as String,
      rawFilename: row['raw_filename'] as String,
      localUri: row['local_uri'] as String?,
      encodedPayload: row['encoded_payload'] as String?,
      byteLength: (row['byte_length'] as num).toInt(),
      totalSheets: (row['total_sheets'] as num).toInt(),
      resumeSheet: (row['resume_sheet'] as num?)?.toInt() ?? 1,
      pinnedFavorite: (row['pinned_fav'] as num?)?.toInt() == 1,
      cameraOrigin: (row['camera_origin'] as num?)?.toInt() == 1,
      collectionKey: (row['collection_key'] as String?) ?? 'col_academic',
      categoryLabel: (row['category_label'] as String?) ?? 'Academic',
      summaryNote: (row['summary_note'] as String?) ?? '',
      addedAt:
          DateTime.tryParse(row['added_iso'] as String? ?? '') ?? DateTime.now(),
      editedAt:
          DateTime.tryParse(row['edited_iso'] as String? ?? '') ?? DateTime.now(),
      viewedAt: row['viewed_iso'] != null
          ? DateTime.tryParse(row['viewed_iso'] as String)
          : null,
    );
  }
}
