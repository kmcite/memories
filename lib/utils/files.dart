import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Writes picked image bytes into the app's documents directory so they
/// survive cache cleanup, and returns the new absolute path.
Future<String> importMediaBytes(String basename, List<int> bytes) async {
  final docs = await getApplicationDocumentsDirectory();
  final dir = Directory(p.join(docs.path, 'media'));
  await dir.create(recursive: true);
  final name = '${DateTime.now().microsecondsSinceEpoch}_$basename';
  final dest = p.join(dir.path, name);
  await File(dest).writeAsBytes(bytes);
  return dest;
}

/// Copies a picked media file into the app's documents directory so it
/// survives cache cleanup, and returns the new absolute path.
Future<String> importMediaFile(String sourcePath) async {
  final docs = await getApplicationDocumentsDirectory();
  final dir = Directory(p.join(docs.path, 'media'));
  await dir.create(recursive: true);
  final name =
      '${DateTime.now().microsecondsSinceEpoch}_${p.basename(sourcePath)}';
  final dest = p.join(dir.path, name);
  await File(sourcePath).copy(dest);
  return dest;
}
