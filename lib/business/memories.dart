import 'package:memories/domain/repositories/memories_repository.dart';
import 'package:memories/domain/models/memory.dart';
import 'package:memories/utils/provider.dart';
import 'package:memories/utils/reactive.dart';

final memoriesProvider = provider(
  (f) => Memories(memoriesRepositoryProvider(f)),
);

class Memories extends ListSignal<Memory> {
  Memories(this.memoriesRepository) : super([]) {
    memoriesRepository.watch().listen(set);
  }

  final MemoriesRepository memoriesRepository;

  void delete(int id) async {
    await memoriesRepository.remove(id);
  }
}
