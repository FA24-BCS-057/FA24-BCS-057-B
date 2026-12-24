import 'package:sqflite/sqflite.dart';

bool shouldUseFfiSqlite({bool useInMemoryForTests = false}) => false;

DatabaseFactory resolveSqliteFactory({bool useInMemoryForTests = false}) {
  throw UnsupportedError('SQLite factory is not used on Web preview.');
}

Future<int> readFileLengthSafe(String path) async => 0;
