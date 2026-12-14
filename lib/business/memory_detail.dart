import 'package:file_picker/file_picker.dart';
import 'package:memories/domain/repositories/memories_repository.dart';
import 'package:memories/domain/models/memory.dart';
import 'package:memories/utils/provider.dart';
import 'package:memories/utils/reactive.dart';
import 'package:memories/utils/files.dart';

final memoryDetailProvider = provider(
  (f) => MemoryDetail(
    memoriesRepositoryProvider(f),
  ),
);

class MemoryDetail {
  MemoryDetail(this.memoriesRepository);

  final MemoriesRepository memoriesRepository;
  final fullscreen = signal(false);
  final memory = signal<Memory?>(null);
  final memoryMedia = signal<MemoryMedia?>(null);

  /// Picks an image, copies it into the app documents directory, attaches it
  /// to the current memory and persists both the media row and the relation.
  Future<void> pickImage() async {
    final current = memory();
    if (current == null) return;
    final picked = await FilePicker.pickFiles(type: FileType.image);
    final path = picked.firstOrNull?.path;
    if (path == null) return;
    final imported = await importMediaFile(path);
    current.media.add(MemoryMedia(path: imported));
    await memoriesRepository.put(current);
    // Same instance was mutated; force listeners to re-run.
    memory.set(current);
  }

  void saveMemory() {
    if (memory() != null) memoriesRepository.put(memory()!);
  }

  void onFullscreenToggled() => fullscreen.value = !fullscreen.value;
}
