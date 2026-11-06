class Participant {
  final String id;
  final String name;
  final int? age;
  final String? notes;
  final DateTime createdAt;

  const Participant({
    required this.id,
    required this.name,
    this.age,
    this.notes,
    required this.createdAt,
  });

  Participant copyWith({
    String? id,
    String? name,
    int? age,
    String? notes,
    DateTime? createdAt,
  }) {
    return Participant(
      id: id ?? this.id,
      name: name ?? this.name,
      age: age ?? this.age,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
