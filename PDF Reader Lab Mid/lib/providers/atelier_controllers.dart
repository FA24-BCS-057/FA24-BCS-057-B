import 'package:flutter/foundation.dart';

import '../models/manuscript_entity.dart';
import '../models/studio_entities.dart';
import '../repositories/manuscript_repository.dart';
import '../services/atelier_export_dispatcher.dart';

enum CatalogSortOrder057 { recentOpened, titleAsc, modifiedDate, sizeBytes }

class AtelierPrefsController extends ChangeNotifier {
  final ManuscriptRepository057 _repo;
  StudioPreferences057 _prefs = const StudioPreferences057();
  HabitChimeAlert057? _activeBanner;

  AtelierPrefsController(this._repo);

  StudioPreferences057 get prefs => _prefs;
  HabitChimeAlert057? get activeBanner => _activeBanner;

  Future<void> loadFromVault() async {
    _prefs = await _repo.loadPrefs();
    notifyListeners();
  }

  Future<void> applyPrefs(StudioPreferences057 next) async {
    _prefs = next;
    await _repo.persistPrefs(next);
    notifyListeners();
  }

  Future<void> restoreFactoryDefaults() async {
    _prefs = const StudioPreferences057();
    await _repo.persistPrefs(_prefs);
    notifyListeners();
  }

  void dismissBanner() {
    _activeBanner = null;
    notifyListeners();
  }

  Future<HabitChimeAlert057> triggerHabitChime({String? suggestedDoc}) async {
    final alert = await AtelierExportDispatcher057.fireReadingHabitChime(
      chimeName: _prefs.chimeSound,
      doneMin: _prefs.loggedMinutesToday,
      targetMin: _prefs.dailyReadingTargetMin,
      suggestedDoc: suggestedDoc,
    );
    _activeBanner = alert;
    notifyListeners();
    return alert;
  }
}

class AtelierCatalogController extends ChangeNotifier {
  final ManuscriptRepository057 repository;

  bool isBusy = true;
  int currentTab = 0; // 0: Dashboard, 1: My Files, 2: Collections, 3: Profile
  List<ManuscriptEntity057> manuscripts = [];
  List<CollectionBox057> collections = [];
  List<SheetPin057> pins = [];
  List<ReadingSession057> sessions = [];

  String searchTerm = '';
  String selectedCategory = 'All';
  String selectedCollectionKey = 'all';
  CatalogSortOrder057 sortOrder = CatalogSortOrder057.recentOpened;
  bool shelfGridMode = false;

  AtelierCatalogController(this.repository);

  int get totalVaultBytes =>
      manuscripts.fold<int>(0, (acc, m) => acc + m.byteLength);

  int get totalSheetsRead =>
      manuscripts.fold<int>(0, (acc, m) => acc + m.resumeSheet);

  List<ManuscriptEntity057> get pinnedFavorites =>
      manuscripts.where((m) => m.pinnedFavorite).toList();

  List<ManuscriptEntity057> get recentlyViewed {
    final sorted = [...manuscripts];
    sorted.sort((a, b) {
      final ta = a.viewedAt ?? a.editedAt;
      final tb = b.viewedAt ?? b.editedAt;
      return tb.compareTo(ta);
    });
    return sorted.take(6).toList();
  }

  List<ManuscriptEntity057> get visibleManuscripts {
    final q = searchTerm.trim().toLowerCase();
    final filtered = manuscripts.where((m) {
      if (selectedCategory != 'All' &&
          m.categoryLabel.toLowerCase() != selectedCategory.toLowerCase()) {
        return false;
      }
      if (selectedCollectionKey != 'all' &&
          m.collectionKey != selectedCollectionKey) {
        return false;
      }
      if (q.isEmpty) return true;
      return m.displayTitle.toLowerCase().contains(q) ||
          m.rawFilename.toLowerCase().contains(q) ||
          m.categoryLabel.toLowerCase().contains(q) ||
          m.summaryNote.toLowerCase().contains(q);
    }).toList();

    switch (sortOrder) {
      case CatalogSortOrder057.recentOpened:
        filtered.sort((a, b) {
          final ta = a.viewedAt ?? a.editedAt;
          final tb = b.viewedAt ?? b.editedAt;
          return tb.compareTo(ta);
        });
        break;
      case CatalogSortOrder057.titleAsc:
        filtered.sort(
          (a, b) =>
              a.displayTitle.toLowerCase().compareTo(b.displayTitle.toLowerCase()),
        );
        break;
      case CatalogSortOrder057.modifiedDate:
        filtered.sort((a, b) => b.editedAt.compareTo(a.editedAt));
        break;
      case CatalogSortOrder057.sizeBytes:
        filtered.sort((a, b) => b.byteLength.compareTo(a.byteLength));
        break;
    }
    return filtered;
  }

  Future<void> initializeWorkspace() async {
    isBusy = true;
    notifyListeners();
    await repository.prepareCatalog();
    await reloadCatalog();
  }

  Future<void> reloadCatalog() async {
    manuscripts = await repository.loadManuscripts();
    collections = await repository.loadCollections();
    pins = await repository.loadPins();
    sessions = await repository.loadSessions();
    isBusy = false;
    notifyListeners();
  }

  void switchTab(int index) {
    currentTab = index;
    notifyListeners();
  }

  void updateSearchTerm(String value) {
    searchTerm = value;
    notifyListeners();
  }

  void selectCategory(String cat) {
    selectedCategory = cat;
    notifyListeners();
  }

  void selectCollection(String key) {
    selectedCollectionKey = key;
    notifyListeners();
  }

  void changeSort(CatalogSortOrder057 order) {
    sortOrder = order;
    notifyListeners();
  }

  void toggleShelfView() {
    shelfGridMode = !shelfGridMode;
    notifyListeners();
  }

  Future<BatchImportOutcome057> importPdfsFromPicker() async {
    final outcome = await repository.browseAndImportPdfs(
      multiSelect: true,
      collectionKey:
          selectedCollectionKey == 'all' ? 'col_academic' : selectedCollectionKey,
      categoryLabel: selectedCategory == 'All' ? 'Academic' : selectedCategory,
    );
    await reloadCatalog();
    return outcome;
  }

  Future<void> editManuscript({
    required ManuscriptEntity057 ms,
    required String title,
    required String category,
    required String collectionKey,
    required String summary,
  }) async {
    await repository.editAttributes(
      ms: ms,
      newTitle: title,
      category: category,
      collectionKey: collectionKey,
      summary: summary,
    );
    await reloadCatalog();
  }

  Future<ManuscriptEntity057> duplicate(ManuscriptEntity057 ms) async {
    final copy = await repository.cloneManuscript(ms);
    await reloadCatalog();
    return copy;
  }

  Future<void> toggleFavorite(ManuscriptEntity057 ms) async {
    await repository.flipFavorite(ms);
    await reloadCatalog();
  }

  Future<void> deleteManuscript(String uid) async {
    await repository.removeManuscript(uid);
    await reloadCatalog();
  }

  Future<ManuscriptEntity057> recordSheetVisit(
    ManuscriptEntity057 ms,
    int sheet,
  ) async {
    final updated = await repository.updateResumeSheet(ms, sheet);
    manuscripts = await repository.loadManuscripts();
    sessions = await repository.loadSessions();
    notifyListeners();
    return updated;
  }

  Future<void> createPin({
    required ManuscriptEntity057 ms,
    required int sheetNumber,
    required String heading,
    String remark = '',
  }) async {
    await repository.saveSheetPin(
      ms: ms,
      sheetNumber: sheetNumber,
      heading: heading,
      remark: remark,
    );
    pins = await repository.loadPins();
    notifyListeners();
  }

  Future<void> removePin(String pinId) async {
    await repository.removePin(pinId);
    pins = await repository.loadPins();
    notifyListeners();
  }

  Future<void> addCollectionBox({
    required String title,
    required String subtitle,
    required int tintArgb,
  }) async {
    if (title.trim().isEmpty) return;
    await repository.addCollection(
      title: title,
      subtitle: subtitle,
      tintArgb: tintArgb,
    );
    collections = await repository.loadCollections();
    notifyListeners();
  }

  Future<ManuscriptEntity057> saveAnnotatedCopy({
    required ManuscriptEntity057 source,
    required List<MarkupStroke057> markups,
  }) async {
    final copy = await repository.exportMarkedUpCopy(
      source: source,
      markups: markups,
    );
    await reloadCatalog();
    return copy;
  }

  Future<ManuscriptEntity057> saveScannedManuscript({
    required String title,
    required List<Uint8List> sheets,
  }) async {
    final created = await repository.saveEmeraldScan(
      title: title,
      enhancedSheets: sheets,
    );
    await reloadCatalog();
    return created;
  }

  Future<void> clearHistoryLedger() async {
    await repository.clearActivityLedger();
    sessions = [];
    notifyListeners();
  }
}
