// =====================
// COMPONENTE PDF REUTILIZÁVEL
// =====================
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_using_fiverpod_with_pdfx/controllers/pdf_controller.dart';
import 'package:flutter_using_fiverpod_with_pdfx/providers/pedido_provider.dart';
import 'package:pdfx/pdfx.dart';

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
