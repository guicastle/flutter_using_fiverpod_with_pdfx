// =====================
// PÁGINA 2 - DETALHES
// =====================
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_using_fiverpod_with_pdfx/components/pdf_component%20args.dart';
import 'package:flutter_using_fiverpod_with_pdfx/model/pedido.dart';
import 'package:flutter_using_fiverpod_with_pdfx/providers/pedido_provider.dart';

class DetalhesPage extends ConsumerWidget {
  final Pedido pedido; // Recebe o pedido como argumento
  const DetalhesPage({super.key, required this.pedido});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pedido = ref.watch(pedidoSelecionadoProvider);
    // Também podemos observar o estado original dos bytes para mensagens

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
                          const SizedBox(height: 10),
                          // Na DetalhesPage (dentro do build, na coluna de detalhes):
                          Text(
                            'Bytes do PDF (Passado): ${pedido.bytes?.length ?? 'Nulo'}', // Exibe tamanho dos bytes
                            style: const TextStyle(fontSize: 16),
                          ),
                        ],
                      )
                      : const Text('Nenhum pedido selecionado.'),
            ),
          ),
          // Visualização do PDF na página de detalhes, usando o mesmo componente
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              // CORREÇÃO: Usar PdfViewerComponentArgs e passar 'pedido.bytes'
              child: PdfViewerComponentArgs(pdfBytes: pedido!.bytes),
            ),
          ),
        ],
      ),
    );
  }
}
