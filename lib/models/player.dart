class Player {
  final String id;
  final String name;
  final int rating; // 1–5 arası
  final bool isGoalkeeper;

  const Player({
    required this.id,
    required this.name,
    required this.rating,
    this.isGoalkeeper = false,
  });

  Player copyWith({
    String? id,
    String? name,
    int? rating,
    bool? isGoalkeeper,
  }) {
    return Player(
      id: id ?? this.id,
      name: name ?? this.name,
      rating: rating ?? this.rating,
      isGoalkeeper: isGoalkeeper ?? this.isGoalkeeper,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'rating': rating,
      'isGoalkeeper': isGoalkeeper,
    };
  }

  factory Player.fromJson(Map<String, dynamic> json) {
    return Player(
      id: json['id'] as String,
      name: json['name'] as String,
      rating: (json['rating'] as int).clamp(1, 5),
      isGoalkeeper: json['isGoalkeeper'] as bool? ?? false,
    );
  }
}
