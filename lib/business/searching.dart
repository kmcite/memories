import 'package:memories/domain/repositories/memories_repository.dart';
import 'package:memories/domain/models/memory.dart';
import 'package:memories/utils/provider.dart';
import 'package:memories/utils/reactive.dart';

final searchingProvider = provider(
  (f) => Searching(memoriesRepositoryProvider(f)),
);

class Searching {
  Searching(this.memoriesRepository) {
    memoriesRepository.watch().listen(memories.set);
  }

  final MemoriesRepository memoriesRepository;
  final search = signal('');
  final memories = listSignal<Memory>([]);

  late final filteredMemories = computed(
    () {
      final query = search();
      final items = memories();
      if (query.isEmpty) return items;
      return items.where((memo) => memo.title.contains(query)).toList();
    },
  );

  void onSearch(String query) => search.set(query);
}
