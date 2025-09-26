import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'dart:typed_data'; // Para Uint8List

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
// SIMULAÇÃO DE CARREGAMENTO DE BYTES
// =====================
Future<Uint8List> loadPdfBytesFromAsset() async {
  // Apenas carregamos um PDF específico para este exemplo cru
  const String path = 'assets/data/pdf_exemplo.pdf';
  debugPrint('DEBUG: Tentando carregar PDF do asset: $path');
  try {
    final data = await rootBundle.load(path);
    final bytes = data.buffer.asUint8List();
    debugPrint('DEBUG: Carregou ${bytes.length} bytes do asset.');
    return bytes;
  } catch (e) {
    debugPrint('DEBUG: ERRO ao carregar asset $path: $e');
    rethrow; // Relança o erro para ser tratado
  }
}

// =====================
// APP PRINCIPAL
// =====================
void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Exemplo Cru de Bytes',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.green),
      home: const FirstPage(),
    );
  }
}

// =====================
// PRIMEIRA PÁGINA
// =====================
class FirstPage extends StatefulWidget {
  const FirstPage({super.key});

  @override
  State<FirstPage> createState() => _FirstPageState();
}

class _FirstPageState extends State<FirstPage> {
  Documento? documentoAtual; // O documento que será carregado e passado

  @override
  void initState() {
    super.initState();
    // Carrega o PDF assim que a página é inicializada
    _loadDocument();
  }

  Future<void> _loadDocument() async {
    debugPrint('DEBUG: Iniciando carregamento do documento na FirstPage...');
    try {
      final bytes = await loadPdfBytesFromAsset();
      // Cria o Documento com os bytes carregados
      setState(() {
        documentoAtual = Documento(
          id: 1,
          titulo: 'Meu Primeiro Documento',
          bytes: bytes,
        );
      });
      debugPrint(
        'DEBUG: Documento carregado e estado atualizado. Bytes: ${documentoAtual?.bytes?.length ?? 0}',
      );
    } catch (e) {
      debugPrint('DEBUG: Erro ao carregar documento: $e');
      // Trate o erro, talvez mostre uma mensagem na tela
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Primeira Página (Dados Crus)')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (documentoAtual == null)
              const CircularProgressIndicator()
            else ...[
              Text(
                'ID do Documento: ${documentoAtual!.id}',
                style: const TextStyle(fontSize: 20),
              ),
              Text(
                'Título: ${documentoAtual!.titulo}',
                style: const TextStyle(fontSize: 24),
              ),
              Text(
                'Bytes do PDF: ${documentoAtual!.bytes?.length ?? "Nulo/Vazio"}',
                style: const TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: () {
                  // Só navega se o documento estiver carregado e tiver bytes
                  if (documentoAtual != null &&
                      documentoAtual!.bytes != null &&
                      documentoAtual!.bytes!.isNotEmpty) {
                    debugPrint(
                      'DEBUG: Navegando para a Segunda Página com bytes: ${documentoAtual!.bytes!.length}',
                    );
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (context) => SecondPage(
                              documento: documentoAtual!,
                            ), // Passa o Documento com bytes
                      ),
                    );
                  } else {
                    debugPrint(
                      'DEBUG: Documento ainda não carregado ou bytes vazios. Não navegando.',
                    );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Aguarde o carregamento do documento.'),
                      ),
                    );
                  }
                },
                child: const Text('Ir para a Segunda Página'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// =====================
// SEGUNDA PÁGINA
// =====================
class SecondPage extends StatelessWidget {
  final Documento documento; // Recebe o Documento completo como argumento

  const SecondPage({super.key, required this.documento});

  @override
  Widget build(BuildContext context) {
    debugPrint(
      'DEBUG: Segunda Página construída. Bytes recebidos: ${documento.bytes?.length ?? 0}',
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Segunda Página (Detalhes)')),
      body: Center(
        child: Column(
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
        ),
      ),
    );
  }
}
