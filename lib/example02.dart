import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfx/pdfx.dart';

// =====================
// MODELO DO PEDIDO
// =====================
class Pedido {
  final int id;
  final String titulo;

  Pedido(this.id, this.titulo);
}

// =====================
// PROVIDERS COM RIVERPOD
// =====================

// Pedido selecionado
final pedidoSelecionadoProvider = StateProvider<Pedido?>((ref) => null);

// PDF bytes carregados (agora um AsyncValue para lidar com estados de carregamento/erro)
final pdfBytesProvider = StateNotifierProvider<
  PdfBytesNotifier,
  AsyncValue<Uint8List?>
>((ref) {
  debugPrint(
    'pdfBytesProvider: Provedor PdfBytesNotifier criado/reconstruído.',
  );
  // REMOVIDO: ref.keepAlive();
  // REMOVIDO: a instrução para não usar autoDispose foi aplicada indiretamente,
  // pois o StateNotifierProvider por padrão já não auto-descarta.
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
      final bytes = await fetchPdfFromApi(pedidoId);
      if (bytes.isNotEmpty) {
        state = AsyncValue.data(bytes);
        debugPrint(
          'PdfBytesNotifier: PDF carregado com ${bytes.length} bytes.',
        );
      } else {
        state = AsyncValue.error(
          'Erro: Bytes do PDF vazios após carregamento. Verifique os assets.',
          StackTrace.current,
        );
        debugPrint(
          'PdfBytesNotifier: ERRO: Bytes do PDF vazios para pedido $pedidoId. Isso indica que o asset não foi carregado corretamente ou está vazio.',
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

// NOVO: Notifier para o PdfControllerPinch
class PdfControllerNotifier extends StateNotifier<PdfControllerPinch?> {
  PdfControllerNotifier() : super(null); // Inicia sem controlador

  void setControllerFromBytes(Uint8List? bytes) {
    if (bytes != null && bytes.isNotEmpty) {
      try {
        // Importante: Descarte o controlador antigo antes de criar um novo
        state?.dispose(); // Garante que o controlador anterior é liberado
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

// NOVO: Provedor para o PdfControllerPinch, usando o PdfControllerNotifier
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

// =====================
// APP PRINCIPAL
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
// COMPONENTE PDF REUTILIZÁVEL
// =====================
class PdfViewerComponent extends ConsumerWidget {
  const PdfViewerComponent({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Agora, observamos o provedor do controlador do PDF
    final pdfController = ref.watch(pdfControllerProvider);
    // Também podemos observar o estado original dos bytes para mensagens
    final pdfBytesAsyncValue = ref.watch(pdfBytesProvider);

    debugPrint(
      'PdfViewerComponent: Estado atual do pdfBytesProvider no build: $pdfBytesAsyncValue',
    );
    debugPrint(
      'PdfViewerComponent: pdfController é nulo? ${pdfController == null}',
    );

    // Usamos o when para lidar com os estados de carregamento/erro dos bytes
    return pdfBytesAsyncValue.when(
      data: (pdfBytes) {
        if (pdfBytes != null && pdfBytes.isNotEmpty && pdfController != null) {
          debugPrint(
            'PdfViewerComponent: Renderizando PDF com ${pdfBytes.length} bytes e controlador.',
          );
          return PdfViewPinch(
            controller: pdfController, // Usa o controlador do provedor
          );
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
            // Esta mensagem agora indica um problema com o carregamento ou o controlador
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

// =====================
// PÁGINA 1 - LISTA + PDF
// =====================
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pedidoSelecionado = ref.watch(pedidoSelecionadoProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lista de Pedidos'),
        actions: [
          if (pedidoSelecionado != null)
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const DetalhesPage()),
                );
              },
              child: const Text("Ver detalhes"),
            ),
        ],
      ),
      body: Row(
        children: [
          // Lista de Pedidos
          Expanded(
            flex: 2,
            child: ListView.builder(
              itemCount: 10, // 10 pedidos de exemplo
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
                  },
                );
              },
            ),
          ),
          // Visualização do PDF usando o novo componente
          const Expanded(
            flex: 3,
            child: Padding(
              padding: EdgeInsets.all(8.0),
              child: PdfViewerComponent(), // Usando o componente aqui
            ),
          ),
        ],
      ),
    );
  }
}

// =====================
// PÁGINA 2 - DETALHES
// =====================
class DetalhesPage extends ConsumerWidget {
  const DetalhesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pedido = ref.watch(pedidoSelecionadoProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Detalhes do Pedido')),
      body: Row(
        children: [
          Expanded(
            flex: 2,
            child: Center(
              child:
                  pedido != null
                      ? Column(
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
                        ],
                      )
                      : const Text('Nenhum pedido selecionado.'),
            ),
          ),
          // Visualização do PDF na página de detalhes, usando o mesmo componente
          const Expanded(
            flex: 3,
            child: Padding(
              padding: EdgeInsets.all(8.0),
              child: PdfViewerComponent(), // Reutilizando o componente aqui
            ),
          ),
        ],
      ),
    );
  }
}
