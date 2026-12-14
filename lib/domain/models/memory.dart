class Memory {
  int id;
  String title;
  String description;
  DateTime createdAt;
  String mood;
  String location;
  bool isPrivate;
  bool isPinned;

  final List<MemoryMedia> media = [];
  final List<MemoryTag> tags = [];

  Memory({
    this.id = 0,
    this.title = '',
    this.description = '',
    DateTime? createdAt,
    this.mood = '😊',
    this.location = '',
    this.isPrivate = false,
    this.isPinned = false,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'createdAt': createdAt.toIso8601String(),
        'mood': mood,
        'location': location,
        'isPrivate': isPrivate,
        'isPinned': isPinned,
        'mediaIds': media.map((m) => m.id).toList(),
        'tagIds': tags.map((t) => t.id).toList(),
      };

  factory Memory.fromJson(Map<String, dynamic> json) {
    final memory = Memory(
      id: json['id'] as int? ?? 0,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : null,
      mood: json['mood'] as String? ?? '😊',
      location: json['location'] as String? ?? '',
      isPrivate: json['isPrivate'] as bool? ?? false,
      isPinned: json['isPinned'] as bool? ?? false,
    );
    memory._mediaIds = (json['mediaIds'] as List?)?.cast<int>() ?? [];
    memory._tagIds = (json['tagIds'] as List?)?.cast<int>() ?? [];
    return memory;
  }

  List<int> _mediaIds = [];
  List<int> _tagIds = [];

  void attachFromStores({
    required Map<int, MemoryMedia> mediaById,
    required Map<int, MemoryTag> tagsById,
  }) {
    media
      ..clear()
      ..addAll(
        _mediaIds.map((id) => mediaById[id]).whereType<MemoryMedia>(),
      );
    tags
      ..clear()
      ..addAll(
        _tagIds.map((id) => tagsById[id]).whereType<MemoryTag>(),
      );
  }
}

class MemoryMedia {
  int id;
  String path;
  String type;
  String? note;

  MemoryMedia({
    this.id = 0,
    this.path = '',
    this.type = 'image',
    this.note,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'path': path,
        'type': type,
        if (note != null) 'note': note,
      };

  factory MemoryMedia.fromJson(Map<String, dynamic> json) => MemoryMedia(
        id: json['id'] as int? ?? 0,
        path: json['path'] as String? ?? '',
        type: json['type'] as String? ?? 'image',
        note: json['note'] as String?,
      );
}

class MemoryTag {
  int id;
  String value;

  MemoryTag({this.id = 0, this.value = ''});

  Map<String, dynamic> toJson() => {'id': id, 'value': value};

  factory MemoryTag.fromJson(Map<String, dynamic> json) => MemoryTag(
        id: json['id'] as int? ?? 0,
        value: json['value'] as String? ?? '',
      );
}