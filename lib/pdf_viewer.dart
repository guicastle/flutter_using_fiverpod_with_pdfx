import 'package:flutter/material.dart';
import 'dart:typed_data'; // Para Uint8List
import 'package:pdfx/pdfx.dart'; // Importa pdfx

/// Um widget reutilizável para exibir um PDF a partir de seus bytes.
class PdfViewerWidget extends StatelessWidget {
  final Uint8List? pdfBytes;

  const PdfViewerWidget({
    super.key,
    required this.pdfBytes, // Recebe os bytes diretamente
  });

  @override
  Widget build(BuildContext context) {
    debugPrint(
      'PdfViewerWidget: Build. Bytes recebidos: ${pdfBytes?.length ?? 0}',
    );

    // Verifica se os bytes são válidos antes de tentar renderizar o PDF
    if (pdfBytes != null && pdfBytes!.isNotEmpty) {
      try {
        // Cria o PdfControllerPinch diretamente aqui
        final PdfControllerPinch controller = PdfControllerPinch(
          document: PdfDocument.openData(pdfBytes!),
        );
        return PdfViewPinch(controller: controller);
      } catch (e) {
        debugPrint('PdfViewerWidget: ERRO ao inicializar PdfController: $e');
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 50),
              const SizedBox(height: 10),
              Text('Erro ao carregar PDF: $e'),
              const Text('Verifique os bytes do documento.'),
            ],
          ),
        );
      }
    } else {
      // Mensagem para quando os bytes são nulos ou vazios
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.picture_as_pdf, color: Colors.grey, size: 50),
            SizedBox(height: 10),
            Text('Nenhum PDF disponível ou bytes vazios.'),
            Text('Aguardando carregamento...'),
          ],
        ),
      );
    }
  }
}
