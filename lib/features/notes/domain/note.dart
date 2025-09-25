class Note {
  final String id;
  final String title;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int color;
  final bool pinned;
  final List<NoteAttachment> attachments;

  const Note({
    required this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    required this.color,
    this.pinned = false,
    this.attachments = const [],
  });

  Note copyWith({
    String? id,
    String? title,
    String? content,
    DateTime? createdAt,
    DateTime? updatedAt,
    int? color,
    bool? pinned,
    List<NoteAttachment>? attachments,
  }) {
    return Note(
      id: id ?? this.id,
      title: title ?? this.title,
      content: content ?? this.content,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      color: color ?? this.color,
      pinned: pinned ?? this.pinned,
      attachments: attachments ?? this.attachments,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'updatedAt': updatedAt.millisecondsSinceEpoch,
      'color': color,
      'pinned': pinned,
      'attachments': attachments.map((a) => a.toJson()).toList(),
    };
  }

  factory Note.fromJson(Map<String, dynamic> json) {
    return Note(
      id: json['id'] as String,
      title: json['title'] as String,
      content: json['content'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt'] as int),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(json['updatedAt'] as int),
      color: json['color'] as int,
      pinned: (json['pinned'] as bool?) ?? false,
      attachments: ((json['attachments'] as List<dynamic>?) ?? const [])
          .map((e) => NoteAttachment.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class NoteAttachment {
  final String id;
  final AttachmentType type;
  final String path;
  final int createdAtMs;

  const NoteAttachment({
    required this.id,
    required this.type,
    required this.path,
    required this.createdAtMs,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'path': path,
    'createdAtMs': createdAtMs,
  };

  factory NoteAttachment.fromJson(Map<String, dynamic> json) => NoteAttachment(
    id: json['id'] as String,
    type: AttachmentType.values.firstWhere(
      (t) => t.name == json['type'],
      orElse: () => AttachmentType.image,
    ),
    path: json['path'] as String,
    createdAtMs: json['createdAtMs'] as int,
  );
}

enum AttachmentType { image, video, audio }
