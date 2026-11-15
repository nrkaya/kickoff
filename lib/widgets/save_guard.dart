import 'package:flutter/material.dart';

const saveFailedMessage =
    'Kaydedilemedi. Telefonda boş yer olduğundan emin olup tekrar dene.';

/// [save] işini dener. Telefon kaydı yazamazsa (ör. depolama dolu) sessiz
/// kalmak yerine [message] ile haber verir. Başarılıysa true döner.
Future<bool> trySave(
  BuildContext context,
  Future<void> Function() save, {
  String message = saveFailedMessage,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await save();
    return true;
  } catch (_) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    return false;
  }
}
