import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PdfBytesNotifier extends StateNotifier<AsyncValue<Uint8List?>> {
  PdfBytesNotifier() : super(const AsyncValue.data(null)) {
    addListener((state) {
      debugPrint('PdfBytesNotifier: ESTADO ALTERADO para: $state');
      if (state.hasValue && state.value != null) {
        debugPrint(
          'PdfBytesNotifier: Conteúdo do estado (tamanho): ${state.value!.length} bytes.',
        );
      }
    });
  }

  Future<void> loadPdfForPedido(int pedidoId) async {
    state = const AsyncValue.loading();
    debugPrint(
      'PdfBytesNotifier: Iniciando carregamento para pedido $pedidoId...',
    );
    try {
      // ALTERADO: A lógica de cache e fetch agora está concentrada aqui para orquestrar.
      Uint8List? bytes;
      // Chave única para o PDF no cache
      final String cacheKey = 'pdf_$pedidoId';

      // 1. Tenta obter do cache primeiro
      debugPrint(
        'PdfBytesNotifier: Tentando carregar PDF do cache para $cacheKey...',
      );
      final fileInfo = await DefaultCacheManager().getFileFromCache(cacheKey);

      if (fileInfo != null && fileInfo.file.existsSync()) {
        bytes = await fileInfo.file.readAsBytes();
        if (bytes.isNotEmpty) {
          debugPrint(
            'PdfBytesNotifier: PDF carregado DO CACHE para $cacheKey, ${bytes.length} bytes.',
          );
        } else {
          // Se o arquivo do cache está vazio, trata como erro e tenta recarregar
          debugPrint(
            'PdfBytesNotifier: Arquivo do cache para $cacheKey está vazio. Recarregando da "API".',
          );
          bytes = await fetchPdfFromApi(pedidoId); // Recarrega da "API"
          if (bytes.isNotEmpty) {
            await DefaultCacheManager().putFile(
              cacheKey,
              bytes,
            ); // Salva no cache se recarregou
            debugPrint(
              'PdfBytesNotifier: PDF recarregado da "API" e salvo no cache.',
            );
          }
        }
      } else {
        // 2. Se não está no cache, busca da "API"
        debugPrint(
          'PdfBytesNotifier: PDF NÃO ENCONTRADO no cache para $cacheKey. Buscando da "API"...',
        );
        bytes = await fetchPdfFromApi(pedidoId);
        // 3. Após buscar da "API", salva no cache
        if (bytes.isNotEmpty) {
          await DefaultCacheManager().putFile(cacheKey, bytes);
          debugPrint(
            'PdfBytesNotifier: PDF carregado da "API" e salvo no cache para $cacheKey.',
          );
        }
      }

      if (bytes.isNotEmpty) {
        state = AsyncValue.data(bytes);
      } else {
        state = AsyncValue.error(
          'Erro: Bytes do PDF vazios ou não encontrados após cache/API para pedido $pedidoId.',
          StackTrace.current,
        );
        debugPrint(
          'PdfBytesNotifier: ERRO: Bytes do PDF vazios ou nulos após tentativa de carregamento para pedido $pedidoId.',
        );
      }
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      debugPrint(
        'PdfBytesNotifier: Erro fatal ao carregar PDF para pedido $pedidoId: $e',
      );
    }
  }
}

// =====================
// SIMULAÇÃO DE "API"
// =====================
Future<Uint8List> fetchPdfFromApi(int pedidoId) async {
  await Future.delayed(const Duration(seconds: 1));

  final pdfPaths = [
    'assets/data/pdf_exemplo.pdf',
    'assets/data/pdf_exemplo2.pdf',
    'assets/data/pdf_exemplo3.pdf',
  ];

  final index = pedidoId % pdfPaths.length;
  final path = pdfPaths[index];
  debugPrint('fetchPdfFromApi: Tentando carregar PDF do path: $path');

  try {
    final data = await rootBundle.load(path);
    final bytes = data.buffer.asUint8List();
    if (bytes.isEmpty) {
      debugPrint(
        'fetchPdfFromApi: AVISO: Asset "$path" foi carregado, mas retornou bytes vazios.',
      );
    } else {
      debugPrint(
        'fetchPdfFromApi: Carregou ${bytes.length} bytes do asset "$path".',
      );
    }
    return bytes;
  } catch (e) {
    debugPrint('fetchPdfFromApi: ERRO ao carregar asset "$path": $e');
    throw Exception(
      'Falha ao carregar asset PDF: $path. Verifique o caminho e o pubspec.yaml. Erro: $e',
    );
  }
}
