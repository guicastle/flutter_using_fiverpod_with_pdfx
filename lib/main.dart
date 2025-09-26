// // main
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:flutter_using_fiverpod_with_pdfx/home_page.dart';

// // =====================
// // APP PRINCIPAL
// // =====================
// void main() {
//   runApp(const ProviderScope(child: MyApp()));
// }

// class MyApp extends StatelessWidget {
//   const MyApp({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return MaterialApp(
//       debugShowCheckedModeBanner: false,
//       title: 'Pedidos PDF Web',
//       theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),
//       home: const HomePage(),
//     );
//   }
// }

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
final pdfBytesProvider =
    StateNotifierProvider<PdfBytesNotifier, AsyncValue<Uint8List?>>((ref) {
      return PdfBytesNotifier();
    });

class PdfBytesNotifier extends StateNotifier<AsyncValue<Uint8List?>> {
  PdfBytesNotifier()
    : super(const AsyncValue.data(null)); // Estado inicial: sem PDF

  Future<void> loadPdfForPedido(int pedidoId) async {
    // Se já estiver carregando, não faz nada para evitar múltiplas chamadas
    if (state is AsyncLoading) {
      // NOVO: Bloqueia se já estiver carregando
      debugPrint(
        'PdfBytesNotifier: Já está carregando. Ignorando nova chamada para pedido $pedidoId.',
      );
      return;
    }

    state = const AsyncValue.loading(); // Define estado como carregando
    debugPrint(
      'PdfBytesNotifier: Iniciando carregamento para pedido $pedidoId...',
    );
    try {
      final bytes = await fetchPdfFromApi(pedidoId);
      state = AsyncValue.data(bytes); // Define estado com os dados
    } catch (e, st) {
      state = AsyncValue.error(e, st); // Define estado de erro
      debugPrint('Erro ao carregar PDF: $e');
    }
  }
}

// =====================
// SIMULAÇÃO DE "API"
// =====================
Future<Uint8List> fetchPdfFromApi(int pedidoId) async {
  // Simula delay de requisição
  await Future.delayed(const Duration(seconds: 1));

  // Seleciona o PDF correspondente ao pedido
  final pdfPaths = [
    'assets/data/pdf_exemplo.pdf',
    'assets/data/pdf_exemplo2.pdf',
    'assets/data/pdf_exemplo3.pdf',
  ];

  // Garante que o índice não ultrapasse o número de PDFs disponíveis
  // Isso fará com que os PDFs se "repitam" após os 3 primeiros.
  final index = pedidoId % pdfPaths.length;
  final path = pdfPaths[index];

  // Carrega o PDF como se fosse da API
  final data = await rootBundle.load(path);
  return data.buffer.asUint8List();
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
// PÁGINA 1 - LISTA + PDF
// =====================
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pedidoSelecionado = ref.watch(pedidoSelecionadoProvider);

    // Agora observamos um AsyncValue
    final pdfBytesAsyncValue = ref.watch(pdfBytesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lista de Pedidos'),
        actions: [
          if (pedidoSelecionado != null)
            TextButton(
              onPressed: () {
                // ALTERADO: Desabilita o botão se o PDF estiver carregando
                if (pdfBytesAsyncValue.isLoading) {
                  debugPrint(
                    'HomePage: Botão "Ver detalhes" bloqueado: PDF carregando.',
                  );
                  return;
                }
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
              itemCount: 100, // 10 pedidos de exemplo
              itemBuilder: (_, index) {
                final pedido = Pedido(index, 'Pedido #${index + 1}');
                // ALTERADO: Desabilita o ListTile se o PDF estiver carregando
                final bool isLoadingPdf = pdfBytesAsyncValue.isLoading;

                return ListTile(
                  title: Text(pedido.titulo),
                  selected: pedidoSelecionado?.id == pedido.id,
                  // NOVO: Condicionalmente nulo para desabilitar o clique
                  onTap:
                      isLoadingPdf
                          ? null
                          : () async {
                            debugPrint(
                              'HomePage: Clicou em Pedido ${pedido.id}. Carregando: $isLoadingPdf',
                            );
                            ref.read(pedidoSelecionadoProvider.notifier).state =
                                pedido;
                            // Dispara o carregamento do PDF usando o Notifier
                            await ref
                                .read(pdfBytesProvider.notifier)
                                .loadPdfForPedido(pedido.id);
                          },
                );
              },
            ),
          ),
          // Visualização do PDF
          Expanded(
            flex: 3,
            child: pdfBytesAsyncValue.when(
              data: (pdfBytes) {
                if (pdfBytes != null) {
                  return PdfViewPinch(
                    controller: PdfControllerPinch(
                      document: PdfDocument.openData(pdfBytes),
                    ),
                  );
                } else if (pedidoSelecionado != null) {
                  return const Center(
                    child: Text('Carregando PDF ou PDF não encontrado.'),
                  );
                } else {
                  return const Center(
                    child: Text('Selecione um pedido para visualizar o PDF'),
                  );
                }
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error:
                  (err, stack) =>
                      Center(child: Text('Erro ao carregar PDF: $err')),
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
      body: Center(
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
    );
  }
}
