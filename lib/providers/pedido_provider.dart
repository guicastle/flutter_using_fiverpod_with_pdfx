// =====================
// PROVIDERS COM RIVERPOD
// =====================

// Pedido selecionado
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_using_fiverpod_with_pdfx/model/pedido.dart';
import 'package:flutter_using_fiverpod_with_pdfx/providers/pdf_notifier.dart';

final pedidoSelecionadoProvider = StateProvider<Pedido?>((ref) => null);

// PDF bytes carregados (agora um AsyncValue para lidar com estados de carregamento/erro)
final pdfBytesProvider =
    StateNotifierProvider<PdfBytesNotifier, AsyncValue<Uint8List?>>((ref) {
      debugPrint(
        'pdfBytesProvider: Provedor PdfBytesNotifier criado/reconstruído.',
      );
      return PdfBytesNotifier();
    });
