import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:open_filex/open_filex.dart';

import '../models/verification_document_model.dart';

import 'verification_service.dart';

class DocumentViewerService {

  static Future<void> openDocument({

    required BuildContext context,
    required VerificationDocumentModel document,
    required VerificationService verificationService,

  }) async {

    final bytes = await verificationService.viewDocument(
      documentId: document.id,
    );

    if(!context.mounted) return;

    if(document.mimeType.startsWith('image/')){

      await showDialog<void>(
        context: context,
        builder: (dialogContext){

          return Dialog(
            child: Column(
              mainAxisSize: MainAxisSize.min,

              children: [

                Padding(
                  padding: const EdgeInsets.all(12),

                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          document.originalName,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),

                      IconButton(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                        }, 
                        icon: const Icon(Icons.close)
                      ),

                    ],
                  ),
                  
                ),

                SizedBox(

                  height: 350,
                  child: InteractiveViewer(
                    child: Image.memory(
                      bytes,
                      fit: BoxFit.contain,

                      errorBuilder: (context, error, stackTrace) {
                        return const Center(
                          child:  Text('Unable to display image',),
                        );
                      },
                    )
                  ),
                )
              ],
            ),
          );
        }
      );

      return;
    }

    if(document.mimeType != 'application/pdf'){
      throw Exception('Unsupported document type');
    }

    final directory = await getTemporaryDirectory();

    final file = File(
      '${directory.path}/'
      'verification_${document.id}.pdf',
    );
    
    await file.writeAsBytes(
      bytes,
      flush: true,
    );

    final result = await OpenFilex.open(
      file.path,
      type: 'application/pdf',
    );

    if(result.type != ResultType.done){
      throw Exception(result.message);
    }
  }
}