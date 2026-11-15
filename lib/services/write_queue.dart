/// Kayıt değişikliklerini sırayla çalıştırır: aynı anda iki değişiklik
/// gelirse biri diğerinin kaydının üstüne eski listeyi yazmasın.
class WriteQueue {
  Future<void> _last = Future.value();

  /// Sırada bekleyen ya da çalışan iş sayısı.
  int _pending = 0;

  /// [task] kendinden önce sıraya girenler bittikten sonra çalışır. Biri
  /// hata verse de sıradakiler çalışmaya devam eder.
  Future<T> run<T>(Future<T> Function() task) {
    // Sıra boşsa eski zincire bağlanmadan hemen başlar. (Testlerde her
    // test kendi zaman bölgesinde çalışır; bitmiş bir testin zincirine
    // bağlanan iş hiç başlamazdı.)
    final previous = _pending == 0 ? Future<void>.value() : _last;
    _pending++;
    final next = previous.then((_) => task());
    _last = next
        .then<void>((_) {}, onError: (_) {})
        .whenComplete(() => _pending--);
    return next;
  }
}

/// Telefon kaydı yazamadı (shared_preferences başarısız döndü).
class StorageWriteException implements Exception {
  /// Yazılamayan kaydın anahtarı, örneğin "matches".
  final String key;

  const StorageWriteException(this.key);

  @override
  String toString() => 'StorageWriteException: "$key" kaydı yazılamadı';
}

/// Okunamayan kaydın ham halinin saklandığı anahtar, örneğin
/// "players_corrupt".
String corruptKeyOf(String key) => '${key}_corrupt';
