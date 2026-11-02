import 'dart:io';
import 'dart:typed_data';

Future<Uint8List?> loadNativeBytes057(String filePath) async {
  final f = File(filePath);
  if (!await f.exists()) return null;
  return Uint8List.fromList(await f.readAsBytes());
}
