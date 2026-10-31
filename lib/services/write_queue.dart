/// Kayıt değişikliklerini sırayla çalıştırır: aynı anda iki değişiklik
/// gelirse biri diğerinin kaydının üstüne eski listeyi yazmasın.
class WriteQueue {
  Future<void> _last = Future.value();

  /// [task] kendinden önce sıraya girenler bittikten sonra çalışır. Biri
  /// hata verse de sıradakiler çalışmaya devam eder.
  Future<T> run<T>(Future<T> Function() task) {
    final next = _last.then((_) => task());
    _last = next.then<void>((_) {}, onError: (_) {});
    return next;
  }
}
