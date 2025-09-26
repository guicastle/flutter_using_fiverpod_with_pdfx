import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfx/pdfx.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart'; // NOVO: Importa o cache manager

// =====================
// MODELO DO PEDIDO
// =====================
class Pedido {
  final int id;
  final String titulo;
  final Uint8List? bytes;

  Pedido(this.id, this.titulo, {this.bytes});

  Pedido copyWith({Uint8List? bytes}) {
    return Pedido(id, titulo, bytes: bytes ?? this.bytes);
  }
}

// =====================
// PROVIDERS COM RIVERPOD
// =====================

final pedidoSelecionadoProvider = StateProvider<Pedido?>((ref) => null);

final pdfBytesProvider =
    StateNotifierProvider<PdfBytesNotifier, AsyncValue<Uint8List?>>((ref) {
      debugPrint(
        'pdfBytesProvider: Provedor PdfBytesNotifier criado/reconstruído.',
      );
      return PdfBytesNotifier();
    });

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
      final String cacheKey =
          'pdf_$pedidoId'; // Chave única para o PDF no cache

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

// Provedor para o PdfControllerPinch, usando o PdfControllerNotifier (mantido o anterior, pois ele observa pdfBytesProvider)
class PdfControllerNotifier extends StateNotifier<PdfControllerPinch?> {
  PdfControllerNotifier() : super(null);

  void setControllerFromBytes(Uint8List? bytes) {
    if (bytes != null && bytes.isNotEmpty) {
      try {
        state?.dispose();
        state = PdfControllerPinch(document: PdfDocument.openData(bytes));
        debugPrint(
          'PdfControllerNotifier: NOVO PdfControllerPinch criado com ${bytes.length} bytes.',
        );
      } catch (e) {
        debugPrint(
          'PdfControllerNotifier: ERRO ao criar PdfControllerPinch: $e',
        );
        state = null;
      }
    } else {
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
    state?.dispose();
    super.dispose();
  }
}

final pdfControllerProvider =
    StateNotifierProvider<PdfControllerNotifier, PdfControllerPinch?>((ref) {
      final notifier = PdfControllerNotifier();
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

// =====================
// SIMULAÇÃO DE "API"
// =====================
// fetchPdfFromApi agora apenas "baixa" do asset, sem se preocupar com cache.
Future<Uint8List> fetchPdfFromApi(int pedidoId) async {
  await Future.delayed(
    const Duration(seconds: 1),
  ); // Simula delay de requisição

  final pdfPaths = [
    'assets/data/pdf_exemplo.pdf',
    'assets/data/pdf_exemplo2.pdf',
    'assets/data/pdf_exemplo3.pdf',
  ];

  final index = pedidoId % pdfPaths.length;
  final path = pdfPaths[index];
  debugPrint('fetchPdfFromApi: Simulação de API buscando PDF do path: $path');

  try {
    final data = await rootBundle.load(path);
    final bytes = data.buffer.asUint8List();
    if (bytes.isEmpty) {
      debugPrint(
        'fetchPdfFromApi: AVISO: Asset "$path" foi carregado, mas retornou bytes vazios.',
      );
    } else {
      debugPrint(
        'fetchPdfFromApi: Carregou ${bytes.length} bytes do asset "$path" da "API".',
      );
    }
    return bytes;
  } catch (e) {
    debugPrint('fetchPdfFromApi: ERRO ao carregar asset "$path" na "API": $e');
    throw Exception(
      'Falha ao carregar asset PDF na "API": $path. Verifique o caminho e o pubspec.yaml. Erro: $e',
    );
  }
}

// =====================
// APP PRINCIPAL (sem mudanças)
// =====================
void main() {
  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Pedidos PDF Web',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),
      home: const HomePage(),
    );
  }
}

// =====================
// COMPONENTES E PÁGINAS (mantidos os últimos ajustados)
// =====================
// HomePage (completo, com o onPressed assíncrono para garantir a leitura do estado mais recente)
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pedidoSelecionado = ref.watch(pedidoSelecionadoProvider);
    final pdfBytesAsyncValue = ref.watch(pdfBytesProvider);

    debugPrint(
      'debugPrint build pdfBytesAsyncValue HomePage: $pdfBytesAsyncValue',
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lista de Pedidos'),
        actions: [
          if (pedidoSelecionado != null)
            TextButton(
              onPressed: () async {
                final String currentSelectedPedidoId =
                    pedidoSelecionado.id.toString();

                if (currentSelectedPedidoId == "") {
                  debugPrint(
                    'HomePage onPressed: Nenhum pedido selecionado para ver detalhes.',
                  );
                  return;
                }

                // Garante que os bytes do PDF mais recentes estão carregados (ou do cache).
                await ref
                    .read(pdfBytesProvider.notifier)
                    .loadPdfForPedido(pedidoSelecionado.id);

                final Uint8List? finalPdfBytes =
                    ref.read(pdfBytesProvider).value;

                final Pedido pedidoParaNavegar = Pedido(
                  pedidoSelecionado.id,
                  pedidoSelecionado.titulo,
                  bytes: finalPdfBytes,
                );

                debugPrint(
                  'HomePage onPressed: Navegando com Pedido #${pedidoParaNavegar.id}. Bytes finais para Detalhes: ${pedidoParaNavegar.bytes?.length ?? 0}',
                );

                Navigator.push(
                  // ignore: use_build_context_synchronously
                  context,
                  MaterialPageRoute(
                    builder: (_) => DetalhesPage(pedido: pedidoParaNavegar),
                  ),
                );
              },
              child: const Text("Ver detalhes"),
            ),
        ],
      ),
      body: Row(
        children: [
          Expanded(
            flex: 2,
            child: ListView.builder(
              itemCount: 10,
              itemBuilder: (_, index) {
                final pedido = Pedido(index, 'Pedido #${index + 1}');

                return ListTile(
                  title: Text(pedido.titulo),
                  selected: pedidoSelecionado?.id == pedido.id,
                  onTap: () async {
                    ref.read(pedidoSelecionadoProvider.notifier).state = pedido;

                    await ref
                        .read(pdfBytesProvider.notifier)
                        .loadPdfForPedido(pedido.id);

                    final loadedBytes = ref.read(pdfBytesProvider).value;

                    final updatedPedido = pedido.copyWith(bytes: loadedBytes);

                    ref.read(pedidoSelecionadoProvider.notifier).state =
                        updatedPedido;

                    debugPrint(
                      'HomePage onTap: Pedido #${updatedPedido.id} selecionado. Bytes no Pedido: ${updatedPedido.bytes?.length ?? 0}',
                    );
                  },
                );
              },
            ),
          ),
          const Expanded(
            flex: 3,
            child: Padding(
              padding: EdgeInsets.all(8.0),
              child: PdfViewerComponent(),
            ),
          ),
        ],
      ),
    );
  }
}

// DetalhesPage (completo, recebe Pedido com bytes)
class DetalhesPage extends ConsumerWidget {
  final Pedido pedido;

  const DetalhesPage({super.key, required this.pedido});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    debugPrint(
      'DetalhesPage: Pedido ID: ${pedido.id}, Bytes PDF no Pedido: ${pedido.bytes?.length ?? 0}',
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Detalhes do Pedido')),
      body: Row(
        children: [
          Expanded(
            flex: 2,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'ID do Pedido: ${pedido.id}',
                    style: const TextStyle(fontSize: 20),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Título: ${pedido.titulo}',
                    style: const TextStyle(fontSize: 24),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Bytes do PDF (Passado): ${pedido.bytes?.length ?? 'Nulo'}',
                    style: const TextStyle(fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: PdfViewerComponentArgs(pdfBytes: pedido.bytes),
            ),
          ),
        ],
      ),
    );
  }
}

// PdfViewerComponent (que observa o provedor - usado na HomePage)
class PdfViewerComponent extends ConsumerWidget {
  const PdfViewerComponent({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pdfController = ref.watch(pdfControllerProvider);
    final pdfBytesAsyncValue = ref.watch(pdfBytesProvider);

    debugPrint(
      'PdfViewerComponent: Estado atual do pdfBytesProvider no build: $pdfBytesAsyncValue',
    );
    debugPrint(
      'PdfViewerComponent: pdfController é nulo? ${pdfController == null}',
    );

    return pdfBytesAsyncValue.when(
      data: (pdfBytes) {
        if (pdfBytes != null && pdfBytes.isNotEmpty && pdfController != null) {
          debugPrint(
            'PdfViewerComponent: Renderizando PDF com ${pdfBytes.length} bytes e controlador.',
          );
          return PdfViewPinch(controller: pdfController);
        } else {
          final pedidoSelecionado = ref.watch(pedidoSelecionadoProvider);
          if (pedidoSelecionado == null) {
            debugPrint(
              'PdfViewerComponent: Nenhum pedido selecionado, mostrando mensagem inicial.',
            );
            return const Center(
              child: Text('Selecione um pedido para visualizar o PDF'),
            );
          } else {
            debugPrint(
              'PdfViewerComponent: Pedido selecionado, mas PDF nulo, vazio, ou controlador não disponível.',
            );
            return const Center(
              child: Text(
                'PDF não disponível para este pedido. Verifique os assets ou o controlador!',
              ),
            );
          }
        }
      },
      loading: () {
        debugPrint('PdfViewerComponent: PDF está carregando...');
        return const Center(child: CircularProgressIndicator());
      },
      error: (err, stack) {
        debugPrint('PdfViewerComponent: Erro no provedor de PDF: $err');
        return Center(child: Text('Erro ao carregar PDF: $err'));
      },
    );
  }
}

// PdfViewerComponentArgs (que recebe bytes via argumento - usado na DetalhesPage)
class PdfViewerComponentArgs extends StatelessWidget {
  final Uint8List? pdfBytes;

  const PdfViewerComponentArgs({super.key, this.pdfBytes});

  @override
  Widget build(BuildContext context) {
    debugPrint(
      'PdfViewerComponentArgs: Recebeu bytes: ${pdfBytes?.length ?? 0}',
    );

    if (pdfBytes != null && pdfBytes!.isNotEmpty) {
      return PdfViewPinch(
        controller: PdfControllerPinch(
          document: PdfDocument.openData(pdfBytes!),
        ),
      );
    } else {
      return const Center(child: Text('PDF não disponível ou bytes vazios.'));
    }
  }
}
