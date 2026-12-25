import 'package:flutter/material.dart';

import '../models/verification_application_model.dart';
import '../services/verification_service.dart';

import 'steps/personal_information_step.dart';
import 'steps/farming_information_step.dart';
import 'steps/land_information_step.dart';
import 'steps/document_upload_step.dart';
import 'steps/review_declaration_step.dart';
import 'widgets/verification_progress.dart';


class VerificationFormPage extends StatefulWidget {

  final VerificationApplicationModel application;
  final VerificationService verificationService;

  const VerificationFormPage({
    super.key,
    required this.application,
    required this.verificationService,
  });

  @override 
  State<VerificationFormPage> createState() => _VerificationFormPageState();
}

class _VerificationFormPageState extends State<VerificationFormPage> {
  
  int _currentStep = 0;
  final int _totalSteps = 5;

  late VerificationApplicationModel _application;
  
  bool _isDocumentBusy = false;
  
  bool _isSavingSection = false;

  bool _isSubmittingApplication = false;

  @override
  void initState(){
    super.initState();

    _application = widget.application;
  }


  Future<void> _saveSection(
  String section,
  Map<String, dynamic> data,
) async {

  if (_isSavingSection) return;

  final savingStep = _currentStep;

  setState(() {
    _isSavingSection = true;
  });

  try {

    await widget.verificationService.saveApplication(
      applicationId: _application.id,
      section: section,
      data: data,
    );

    final result = await widget.verificationService
        .getApplication();

    if (!mounted) return;

    final updatedApplication = result.application;

    if (updatedApplication == null ||
        updatedApplication.id != _application.id ||
        updatedApplication.status != 'draft') {

      throw Exception(
        'Application is no longer editable.',
      );
    }

    setState(() {

      _application = updatedApplication;

      if (savingStep < _totalSteps - 1) {
        _currentStep = savingStep + 1;
      }
    });

  } finally {

    if (mounted) {

      setState(() {
        _isSavingSection = false;
      });
    }
  }
}

void _previousStep() {

  if (_isDocumentBusy) return;

  if (_currentStep > 0) {

    setState(() {
      _currentStep--;
    });
  }
}

Future<void> _continueFormDocuments() async {
  final result = await widget.verificationService.getApplication();

  if(!mounted) return;

  final updateApplication = result.application;

  if(updateApplication == null || updateApplication.id != _application.id || updateApplication.status != 'draft'){

    throw Exception(
      'Application is no longer editable',
    );
  }

  setState(() {
    _application = updateApplication;

    _isDocumentBusy = false;

    _currentStep = 4;
  });
}

Future<void> _submitFinalApplication() async {

  await widget.verificationService.submitApplication(
    applicationId: _application.id,
    declarationAccepted: true,
  );

  if (!mounted) return;

  Navigator.pop(context, true);
}



  Widget _buildCurrentStep(){

    switch (_currentStep){
      
      case 0:
        return PersonalInformationStep(
          application: _application, 
          onSave: (data) => _saveSection('personal', data),
        );
      
      case 1 :
        return FarmingInformationStep(
          application: _application, 
          onSave: (data) => _saveSection('farming', data),
        );
      
       case 2:
        return LandInformationStep(
        application: _application,

        onSave: (data) =>
            _saveSection('land', data),
      );

      case 3:

        return DocumentUploadStep(

          application: _application,

          verificationService:
              widget.verificationService,

          onContinue: _continueFormDocuments,

          onBusyChanged: (value) {

            if (!mounted) return;

            setState(() {
              _isDocumentBusy = value;
            });
          },
        );
        

      case 4:
          return ReviewDeclarationStep(
            application: _application,

            verificationService:
                widget.verificationService,

            onSubmit: _submitFinalApplication,

            onBusyChanged: (value) {

              if (!mounted) return;

              setState(() {
                _isSubmittingApplication = value;
              });
            },
          );
      default:
        return const SizedBox.shrink();
    }
  }

  @override

  Widget build(BuildContext Context){

    return Scaffold(
      backgroundColor: const Color(0xFFF7F7EE),

      appBar: AppBar(
        title: const Text('Verification'),
        backgroundColor: const Color(0xFFF7F7EE),
      ),

      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 10,),

              child: VerificationProgress(currentStep: _currentStep, totalStep: _totalSteps),
            ),

            Expanded(
              child: _buildCurrentStep(),
            ),

            if(_currentStep > 0)
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextButton.icon(
                  onPressed: _isSavingSection ? null : _previousStep, 
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Previous Step'),
                ),
              ),
          ],
        )
      ),
    );
  }


}