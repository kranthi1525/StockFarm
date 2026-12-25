import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

import '../../models/document_requirement.dart';
import '../../models/verification_application_model.dart';
import '../../models/verification_document_model.dart';
import 'dart:io';

import '../../services/document_viewer_service.dart';
import '../../services/verification_service.dart';

import '../widgets/document_upload_card.dart';
class DocumentUploadStep extends StatefulWidget {

  final VerificationApplicationModel application;

  final VerificationService verificationService;

  final Future<void> Function() onContinue;

  final ValueChanged<bool> onBusyChanged;

  const DocumentUploadStep({
    super.key,
    required this.application,
    required this.verificationService,
    required this.onContinue,
    required this.onBusyChanged,
  });

  @override
  State<DocumentUploadStep> createState() =>
      _DocumentUploadStepState();
}

class _DocumentUploadStepState extends State<DocumentUploadStep> {

  List<VerificationDocumentModel> _documents = [];

  bool _isLoading = true;

  bool _isBusy = false;

  String? _uploadingType;

  String? _errorMessage;

  @override
  void initState(){

    super.initState();

    _loadDocuments();
  }

  // display messages

  void _showMessage(String message){

    if(!mounted) return ;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // fetch document metadata from backend 

  Future<void> _refreshDocuemnts() async {

    final result = await widget.verificationService.getApplication();

    if(!mounted) return;

    if(result.application?.id != widget.application.id || result.application?.status != 'draft'){

      throw Exception('Application is no longer editable');
    }

    setState(() {
      _documents = result.documents;

      _errorMessage = null;

    });

    
  }

 // initial loading 
  Future<void> _loadDocuments() async{

    setState(() {
        
      _isLoading = true;

      _errorMessage = null;

      });

    try {

      await _refreshDocuemnts();

    } catch (e) {

      if(!mounted) return ;

      setState(() {
        _errorMessage = e.toString();
      });

    } finally {

      if(mounted){
        setState(() {
          _isLoading = false;
        });
      }
    }
  } 

  // Manage busy state 

  void _setBusy(
    bool value, {
      String? documentType,
    }) {

      if(!mounted) return;

      setState(() {
        
        _isBusy = value;

        _uploadingType = value ? documentType : null;
      });

      widget.onBusyChanged(value);
    }

  // select and upload document 
Future<void> _pickAndUpload(
  DocumentRequirement requirement,
) async {

  if (_isBusy) return;

  _setBusy(
    true,
    documentType: requirement.type,
  );

  bool uploadCompleted = false;

  try {

    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: requirement.allowedExtensions,
    );

    if (!mounted) return;

    // User cancelled file selection
    if (result.isEmpty) return;

    if (result.length > 1) {
      throw Exception('Please select only one file');
    }

    final file = result.first;

    // Validate nullable file path
    final String? selectedPath = file.path;

    

    if (selectedPath == null || selectedPath.isEmpty) {
      throw Exception('Unable to access selected file');
    }

    // Convert to non-nullable String
    final String filePath = selectedPath;

    final extension = file.extension?.toLowerCase();

    debugPrint('File name: ${file.name}');
    debugPrint('File extension: $extension');
    debugPrint('Allowed extensions: ${requirement.allowedExtensions}');

    // Validate file extension
    if (!requirement.allowedExtensions.contains(extension)) {
      throw Exception('Unsupported file format');
    }

    // Retrieve actual file size
    final int fileSize = await File(filePath).length();

    if (!mounted) return;

    // Validate empty file
    if (fileSize <= 0) {
      throw Exception('Selected file is empty');
    }

    // Validate maximum file size
    if (fileSize > requirement.maxSizeBytes) {
      throw Exception(
        'Maximum allowed size is '
        '${requirement.maxSizeMB} MB',
      );
    }

    // Validate document count
    if (_documents.length >= 20) {
      throw Exception(
        'Maximum 20 documents are allowed',
      );
    }

    // Calculate existing document storage
    final totalSize = _documents.fold<int>(
      0,
      (total, document) => total + document.fileSize,
    );

    // Validate total storage
    if (totalSize + fileSize > 50 * 1024 * 1024) {
      throw Exception(
        'Total document size cannot exceed 50 MB',
      );
    }

    // Upload document
    await widget.verificationService.uploadDocument(
      applicationid: widget.application.id,
      documentType: requirement.type,
      filePath: filePath,
      fileName: file.name,
    );

    uploadCompleted = true;

    if (!mounted) return;

    await _refreshDocuemnts();

    _showMessage(
      'Document uploaded successfully',
    );

  } catch (e) {

    if (!mounted) return;

    if (uploadCompleted) {

      setState(() {
        _errorMessage =
            'Document uploaded, but the list '
            'could not be refreshed. Please retry.';
      });

    } else {

      _showMessage(e.toString());
    }

  } finally {

    if (mounted) {
      _setBusy(false);
    }
  }
}

  Future<void> _viewDocument(
    VerificationDocumentModel document,
  ) async {

    if(_isBusy) return;

    _setBusy(true);

    try {

      await DocumentViewerService.openDocument(
        context: context, 
        document: document, 
        verificationService: widget.verificationService,
      );

    } catch (e) {

      _showMessage(e.toString());

    } finally {

      if(mounted){
        _setBusy(false);
      }
    }
  }

  // delete uploaded document 

  Future<void> _deleteDocument(
    VerificationDocumentModel document,
  ) async {

    if(_isBusy) return;

    _setBusy(true);

    bool deleteCompleted = false;

    try {

      final confirmed = await showDialog<bool>(

        context: context,

        builder: (dialogContext) {

          return AlertDialog(

            title: const Text(
              'Delete Document?',
            ),

            content: Text(
              'Do you want to delete '
              '${document.originalName}?',
            ),

            actions: [

              TextButton(

                onPressed: () {

                  Navigator.pop(
                    dialogContext,
                    false,
                  );
                },

                child: const Text('Cancel'),
              ),

              TextButton(

                onPressed: () {

                  Navigator.pop(
                    dialogContext,
                    true,
                  );
                },

                child: const Text(
                  'Delete',
                  style: TextStyle(
                    color: Colors.red,
                  ),
                ),
              ),
            ],
          );
        },
      );

      if(!mounted || confirmed != true) return;

      await widget.verificationService.deleteDocument(
        applicationId: document.id,
      );

      deleteCompleted = true;

      await _refreshDocuemnts();

      _showMessage(
        'Document deleted successfully',
      );

    } catch (e) {

      if(!mounted) return;

      if(deleteCompleted){

        setState(() {
          _errorMessage = 'Document deleted, but the list could not be refreshed. please retry';
        });

      } else {

        _showMessage(e.toString());
      }

    } finally {

      if(mounted) {
        _setBusy(false);
      }
    }
  }

  // check whether a document type exist 

  bool _hasDocument(String type){
    return _documents.any(
    (document) => document.documentType == type,
    );
  }

  // find missing required documents 

  List<String> _missingDocuments() {

    final requirements = DocumentRequirement.forApplication(widget.application);

    final missing = <String> [];

    for(final requirement in requirements){

      if(requirement.isRequired && !_hasDocument(requirement.type)){
        missing.add(requirement.title);
      }
    }

    // atleast one land proof is required 

    if(widget.application.landOwnershipType != 'mixed' && !_hasDocument('land_ownership_proof') && !_hasDocument('cultivation_proof')){

      missing.add('Land ownership or cultivation proof');
    }

    return missing;
  }

  // continue to next step 

  Future<void> _continue() async {

    if(_isBusy) return;

    final missing =_missingDocuments();

    if(missing.isNotEmpty){

      await showDialog(
        context: context, 
        builder: (dialogContext){

          return AlertDialog(
            title : const Text('Missing Documents'),

            content: Text(
              missing.map(
                (item) => '* $item',
              ).join('\n'),
            ),

            actions: [
              TextButton(
                onPressed: (){
                  Navigator.pop(dialogContext);
                }, 
                child: const Text('OK')
              ),
            ],
          );
        }
      );
      return ;
    }

    _setBusy(true);

    try {

      await widget.onContinue();

    } catch (e) {

      _showMessage(e.toString());

    } finally {

      if(mounted) {

        _setBusy( false);

      }
    }
  }

  @override
  Widget build(BuildContext context){

    if(_isLoading ){
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if(_errorMessage != null){

      return Center(

        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 16,),

              ElevatedButton(
                onPressed: _isBusy ? null : _loadDocuments, 
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final requirements = DocumentRequirement.forApplication(widget.application);

    final missing = _missingDocuments();

    final totalBytes = _documents.fold<int>(
      0,
      (total, document) => total + document.fileSize,
    );
    
    return ListView(

      padding:  const EdgeInsets.all(20),

      children: [
        const Text(
          'Upload Documents',
          style: TextStyle(
            fontSize: 25,
            fontWeight:  FontWeight.bold,
            color: Color(0xFF214D35)
          ),
        ),

        const SizedBox(height: 8,),

        const Text(
          'Provide supporting documents to verify '
          'your identity and agricultural activities.',
        ),

        const SizedBox(height: 20),

        Container(
          padding: const EdgeInsets.all(16),

          decoration: BoxDecoration(
            color:  const Color(0xFFE6EDE3),
            borderRadius: BorderRadius.circular(12),
          ),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              Row(
                children: [
                  const Icon(
                    Icons.shield_outlined,
                    color: Color(0xFF214D35),
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: Text(
                      missing.isEmpty ? 'All required documents uploaded' : '${missing.length} document requirements remaining',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                ],
              ),

              const SizedBox(height: 10,),
              
              Text(
                '${_documents.length}/20 documents',
              ),

              Text(
                '${(totalBytes / (1024 * 1024))
                    .toStringAsFixed(2)} / 50 MB',
              ),

              const SizedBox(height: 10,),

              LinearProgressIndicator(
                value: (totalBytes/ (50 * 225 *225)). clamp(0.0, 10).toDouble(),
                color: const Color(0xFF214D35),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20,),

        const Text(
          'Upload land ownership proof or cultivation proof. Both may be provided if available.',
        ),

        const SizedBox(height: 16,),

        ...requirements.map((requirement) {

          final matchingDocuments = _documents.where(

            (document) =>
                document.documentType ==
                requirement.type,

          ).toList();

          return DocumentUploadCard(

            requirement: requirement,

            documents: matchingDocuments,

            isUploading:
                _uploadingType == requirement.type,

            onUpload: _isBusy

                ? null

                : () => _pickAndUpload(requirement),

            onView: _isBusy

                ? null

                : (document) =>
                    _viewDocument(document),

            onDelete: _isBusy

                ? null

                : (document) =>
                    _deleteDocument(document),
          );
        }),

        const SizedBox(height: 18,),

        SizedBox(
          height: 52,

          child: ElevatedButton(
            onPressed: _isBusy ? null : _continue,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF214D35),
              foregroundColor: Colors.white,
            ), 
            child: const Text(
              'Save & Continue',
            ),
          ),
        ),
      ],
    );
  }


}