import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_using_fiverpod_with_pdfx/components/pdf_component.dart';
import 'package:flutter_using_fiverpod_with_pdfx/detalhes_page.dart';
import 'package:flutter_using_fiverpod_with_pdfx/model/pedido.dart';
import 'package:flutter_using_fiverpod_with_pdfx/providers/pedido_provider.dart';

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
              onPressed: () {
                final currentSelectedPedidoWithBytes = ref.read(
                  pedidoSelecionadoProvider,
                );

                debugPrint(
                  'HomePage onPressed: Pedido #${currentSelectedPedidoWithBytes!.id} selecionado. Bytes no Pedido: ${currentSelectedPedidoWithBytes.bytes?.length ?? 0}',
                );

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder:
                        (_) => DetalhesPage(
                          pedido: currentSelectedPedidoWithBytes,
                        ),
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

                    // Esta atualização é o que precisamos que se propague para o botão 'Ver detalhes'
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
