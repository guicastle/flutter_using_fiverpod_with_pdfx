import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'dart:typed_data'; // Para Uint8List
import 'package:flutter_riverpod/flutter_riverpod.dart'; // NOVO: Importa Riverpod
import 'package:flutter_cache_manager/flutter_cache_manager.dart'; // Mantido, se você quiser usar o cache

// =====================
// MODELO DE DADOS SIMPLES
// =====================
class Documento {
  final int id;
  final String titulo;
  final Uint8List? bytes; // Os bytes do PDF, pode ser nulo inicialmente

  Documento({
    required this.id,
    required this.titulo,
    this.bytes, // Anulável no construtor
  });

  // Método copyWith para criar uma nova instância com dados atualizados
  Documento copyWith({int? id, String? titulo, Uint8List? bytes}) {
    return Documento(
      id: id ?? this.id,
      titulo: titulo ?? this.titulo,
      bytes: bytes ?? this.bytes,
    );
  }
}

// =====================
// SIMULAÇÃO DE CARREGAMENTO DE BYTES (AGORA COM CACHE, se desejar)
// =====================
// Definimos um DefaultCacheManager para o nosso app
final DefaultCacheManager _cacheManager = DefaultCacheManager();

Future<Uint8List> getPdfBytesFromCacheOrAsset(int documentId) async {
  const String assetPath = 'assets/data/pdf_exemplo.pdf';
  final String cacheKey = 'pdf_doc_$documentId'; // Chave única para o cache

  debugPrint(
    'DEBUG CACHE: Tentando obter PDF $documentId do cache ($cacheKey)...',
  );
  try {
    final fileInfo = await _cacheManager.getFileFromCache(cacheKey);

    if (fileInfo != null && fileInfo.file.existsSync()) {
      final cachedBytes = await fileInfo.file.readAsBytes();
      if (cachedBytes.isNotEmpty) {
        debugPrint(
          'DEBUG CACHE: PDF $documentId carregado DO CACHE. Tamanho: ${cachedBytes.length}',
        );
        return cachedBytes;
      } else {
        debugPrint(
          'DEBUG CACHE: Arquivo em cache para $documentId está vazio. Rebaixando do asset.',
        );
        await _cacheManager.removeFile(cacheKey);
      }
    }

    debugPrint(
      'DEBUG CACHE: PDF $documentId NÃO encontrado no cache ou cache vazio. Carregando do asset...',
    );
    await Future.delayed(
      const Duration(milliseconds: 500),
    ); // Simula delay de rede
    final data = await rootBundle.load(assetPath);
    final bytesFromAsset = data.buffer.asUint8List();

    if (bytesFromAsset.isNotEmpty) {
      debugPrint(
        'DEBUG CACHE: PDF $documentId carregado DO ASSET. Tamanho: ${bytesFromAsset.length}. Salvando no cache...',
      );
      await _cacheManager.putFile(cacheKey, bytesFromAsset);
      debugPrint('DEBUG CACHE: PDF $documentId salvo no cache.');
      return bytesFromAsset;
    } else {
      debugPrint(
        'DEBUG CACHE: ERRO: Asset "$assetPath" retornou bytes vazios.',
      );
      throw Exception('O asset PDF retornou bytes vazios.');
    }
  } catch (e) {
    debugPrint(
      'DEBUG CACHE: ERRO geral ao carregar/caching PDF $documentId: $e',
    );
    rethrow;
  }
}

// =====================
// PROVIDERS COM RIVERPOD
// =====================

/// Provedor que mantém o Documento atualmente selecionado/carregado.
/// Ele pode estar em estado AsyncLoading, AsyncError ou AsyncData.
final documentoProvider =
    StateNotifierProvider<DocumentoNotifier, AsyncValue<Documento?>>((ref) {
      debugPrint(
        'documentoProvider: Provedor DocumentoNotifier criado/reconstruído.',
      );
      return DocumentoNotifier();
    });

class DocumentoNotifier extends StateNotifier<AsyncValue<Documento?>> {
  DocumentoNotifier()
    : super(const AsyncValue.data(null)); // Estado inicial: null

  Future<void> loadDocument(int id, String titulo) async {
    state = const AsyncValue.loading(); // Define estado como carregando
    debugPrint(
      'DocumentoNotifier: Iniciando carregamento para documento ID $id...',
    );
    try {
      final bytes = await getPdfBytesFromCacheOrAsset(
        id,
      ); // Usa a função de carregamento com cache

      final loadedDocument = Documento(id: id, titulo: titulo, bytes: bytes);
      state = AsyncValue.data(
        loadedDocument,
      ); // Atualiza o estado com o documento carregado
      debugPrint(
        'DocumentoNotifier: Documento ID $id carregado com ${bytes.length} bytes.',
      );
    } catch (e, st) {
      state = AsyncValue.error(e, st); // Define estado de erro
      debugPrint('DocumentoNotifier: Erro ao carregar documento ID $id: $e');
    }
  }
}

// =====================
// APP PRINCIPAL
// =====================
void main() {
  runApp(
    // NOVO: ProviderScope é essencial para o Riverpod funcionar
    const ProviderScope(child: MyApp()),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Exemplo Riverpod com PDF',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.green),
      home: const FirstPage(),
      // NOVO: Definindo a rota para a Segunda Página
      routes: {'/second': (context) => const SecondPage()},
    );
  }
}

// =====================
// PRIMEIRA PÁGINA (agora ConsumerWidget)
// =====================
class FirstPage extends ConsumerStatefulWidget {
  // ALTERADO: De StatefulWidget para ConsumerStatefulWidget
  const FirstPage({super.key});

  @override
  ConsumerState<FirstPage> createState() => _FirstPageState(); // ALTERADO: createState para ConsumerState
}

class _FirstPageState extends ConsumerState<FirstPage> {
  // ALTERADO: State para ConsumerState
  @override
  void initState() {
    super.initState();
    // NOVO: Dispara o carregamento do documento usando o Notifier
    // Aqui usamos ID 1 e um título, pois é um exemplo de 1 PDF fixo.
    // O .loadDocument é um Future, e initState não é async, então usamos addPostFrameCallback.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(documentoProvider.notifier)
          .loadDocument(1, 'Meu Primeiro Documento com Riverpod');
    });
  }

  @override
  Widget build(BuildContext context) {
    // NOVO: Observa o estado do documentoProvider
    final documentoAsyncValue = ref.watch(documentoProvider);

    debugPrint(
      'DEBUG: FirstPage build. Estado do documentoProvider: $documentoAsyncValue',
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Primeira Página (Riverpod)')),
      body: Center(
        child: documentoAsyncValue.when(
          // NOVO: Usa .when para lidar com estados AsyncValue
          data: (documentoAtual) {
            if (documentoAtual == null ||
                documentoAtual.bytes == null ||
                documentoAtual.bytes!.isEmpty) {
              return const Text('Nenhum documento carregado ou bytes vazios.');
            }
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'ID do Documento: ${documentoAtual.id}',
                  style: const TextStyle(fontSize: 20),
                ),
                Text(
                  'Título: ${documentoAtual.titulo}',
                  style: const TextStyle(fontSize: 24),
                ),
                Text(
                  'Bytes do PDF: ${documentoAtual.bytes?.length ?? "Nulo/Vazio"}',
                  style: const TextStyle(fontSize: 18),
                ),
                const SizedBox(height: 30),
                ElevatedButton(
                  onPressed: () {
                    // Navega para a Segunda Página. Não precisa passar o documento,
                    // pois a SecondPage irá observá-lo via Riverpod.
                    debugPrint(
                      'DEBUG: Navegando para a Segunda Página (via Riverpod)',
                    );
                    Navigator.pushNamed(context, '/second');
                  },
                  child: const Text('Ir para a Segunda Página'),
                ),
              ],
            );
          },
          loading:
              () => const CircularProgressIndicator(), // NOVO: Mostra loading
          error:
              (err, stack) =>
                  Text('Erro ao carregar: $err'), // NOVO: Mostra erro
        ),
      ),
    );
  }
}

// =====================
// SEGUNDA PÁGINA (agora ConsumerWidget)
// =====================
class SecondPage extends ConsumerWidget {
  // ALTERADO: De StatelessWidget para ConsumerWidget
  const SecondPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // NOVO: Adiciona WidgetRef
    // NOVO: Observa o mesmo provedor de documento.
    final documentoAsyncValue = ref.watch(documentoProvider);

    debugPrint(
      'DEBUG: Segunda Página construída. Estado do documentoProvider: $documentoAsyncValue',
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Segunda Página (Detalhes Riverpod)')),
      body: Center(
        child: documentoAsyncValue.when(
          // NOVO: Usa .when para lidar com estados AsyncValue
          data: (documento) {
            if (documento == null ||
                documento.bytes == null ||
                documento.bytes!.isEmpty) {
              return const Text(
                'Nenhum documento carregado ou bytes vazios na Segunda Página.',
              );
            }
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'ID do Documento: ${documento.id}',
                  style: const TextStyle(fontSize: 20),
                ),
                Text(
                  'Título: ${documento.titulo}',
                  style: const TextStyle(fontSize: 24),
                ),
                Text(
                  'Bytes do PDF: ${documento.bytes?.length ?? "Nulo/Vazio"}',
                  style: const TextStyle(fontSize: 18),
                ),
                const SizedBox(height: 30),
                ElevatedButton(
                  onPressed: () {
                    Navigator.pop(context); // Volta para a página anterior
                  },
                  child: const Text('Voltar'),
                ),
              ],
            );
          },
          loading:
              () => const CircularProgressIndicator(), // NOVO: Mostra loading
          error:
              (err, stack) =>
                  Text('Erro ao carregar: $err'), // NOVO: Mostra erro
        ),
      ),
    );
  }
}
