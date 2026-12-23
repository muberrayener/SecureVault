/// Taranan QR kod beklenen türde değilse veya desteklenmiyorsa fırlatılır.
/// [message] kullanıcıya gösterilir.
class QrContentException implements Exception {
  const QrContentException(this.message);

  final String message;

  @override
  String toString() => message;
}
