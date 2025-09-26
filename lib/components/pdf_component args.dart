import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';

import 'dart:typed_data';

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
