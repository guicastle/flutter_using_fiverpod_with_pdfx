// Provedor para o PdfControllerPinch, usando o PdfControllerNotifier
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_using_fiverpod_with_pdfx/providers/pedido_provider.dart';
import 'package:pdfx/pdfx.dart';

final pdfControllerProvider = StateNotifierProvider<
  PdfControllerNotifier,
  PdfControllerPinch?
>((ref) {
  final notifier = PdfControllerNotifier();

  // Observa o pdfBytesProvider. Quando os bytes mudam, notifica o PdfControllerNotifier.
  ref.listen<AsyncValue<Uint8List?>>(pdfBytesProvider, (_, next) {
    debugPrint(
      'pdfControllerProvider: Ouvindo mudança em pdfBytesProvider: $next',
    );
    next.whenData((bytes) {
      notifier.setControllerFromBytes(bytes);
    });
  });

  return notifier;
});

// NOVO CÓDIGO AQUI: Notifier e Provedor para o PdfControllerPinch
class PdfControllerNotifier extends StateNotifier<PdfControllerPinch?> {
  PdfControllerNotifier() : super(null); // Inicia sem controlador

  void setControllerFromBytes(Uint8List? bytes) {
    if (bytes != null && bytes.isNotEmpty) {
      try {
        // Importante: Descarte o controlador antigo antes de criar um novo
        // para liberar recursos e evitar referências a documentos antigos.
        state?.dispose();
        state = PdfControllerPinch(document: PdfDocument.openData(bytes));
        debugPrint(
          'PdfControllerNotifier: NOVO PdfControllerPinch criado com ${bytes.length} bytes.',
        );
      } catch (e) {
        debugPrint(
          'PdfControllerNotifier: ERRO ao criar PdfControllerPinch: $e',
        );
        state = null; // Em caso de erro, defina o controlador como nulo
      }
    } else {
      // Se não há bytes válidos, descarte o controlador existente e defina como nulo
      state?.dispose();
      state = null;
      debugPrint(
        'PdfControllerNotifier: Bytes nulos ou vazios. Controlador descartado/definido como nulo.',
      );
    }
  }

  @override
  void dispose() {
    debugPrint('PdfControllerNotifier: Disposing controller.');
    state?.dispose(); // Garante que o controlador interno seja descartado
    super.dispose();
  }
}
