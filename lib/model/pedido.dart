import 'dart:typed_data';

class Pedido {
  final int id;
  final String titulo;
  final Uint8List? bytes; // Tornar 'bytes' anulável

  Pedido(
    this.id,
    this.titulo, {
    this.bytes,
  }); // Construtor ajustado para bytes anuláveis

  // Método copyWith para criar uma nova instância com bytes atualizados
  Pedido copyWith({Uint8List? bytes}) {
    return Pedido(id, titulo, bytes: bytes ?? this.bytes);
  }
}
