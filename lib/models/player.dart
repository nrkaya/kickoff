class Player {
  final String id;
  final String name;
  final int rating; // 1–5 arası
  final bool isGoalkeeper;

  /// Forma numarası, 1–99. 0: henüz verilmemiş (numarasız eski kayıt).
  final int number;

  const Player({
    required this.id,
    required this.name,
    required this.rating,
    this.isGoalkeeper = false,
    this.number = 0,
  });

  Player copyWith({
    String? id,
    String? name,
    int? rating,
    bool? isGoalkeeper,
    int? number,
  }) {
    return Player(
      id: id ?? this.id,
      name: name ?? this.name,
      rating: rating ?? this.rating,
      isGoalkeeper: isGoalkeeper ?? this.isGoalkeeper,
      number: number ?? this.number,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'rating': rating,
      'isGoalkeeper': isGoalkeeper,
      'number': number,
    };
  }

  factory Player.fromJson(Map<String, dynamic> json) {
    final number = json['number'];
    return Player(
      id: json['id'] as String,
      name: json['name'] as String,
      rating: (json['rating'] as int).clamp(1, 5),
      isGoalkeeper: json['isGoalkeeper'] as bool? ?? false,
      // Eski kayıtlarda numara yok (ya da 0): 0 kalır, açılışta numara
      // verilir.
      number: number is num && number >= 1 ? number.toInt().clamp(1, 99) : 0,
    );
  }
}
