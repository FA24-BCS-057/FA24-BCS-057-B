import 'dart:io';

import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

bool _sylvaFfiInitialized = false;

bool shouldUseFfiSqlite({bool useInMemoryForTests = false}) {
  return useInMemoryForTests ||
      Platform.isWindows ||
      Platform.isLinux ||
      Platform.isMacOS;
}

DatabaseFactory resolveSqliteFactory({bool useInMemoryForTests = false}) {
  final useFfi = shouldUseFfiSqlite(useInMemoryForTests: useInMemoryForTests);
  if (useFfi && !_sylvaFfiInitialized) {
    sqfliteFfiInit();
    _sylvaFfiInitialized = true;
  }
  return useFfi ? databaseFactoryFfi : databaseFactory;
}

Future<int> readFileLengthSafe(String path) async {
  try {
    final file = File(path);
    if (await file.exists()) {
      return await file.length();
    }
  } catch (_) {}
  return 0;
}
