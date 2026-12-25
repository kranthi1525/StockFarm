import 'package:flutter/material.dart';

import '../../models/verification_application_model.dart';
import '../../models/verification_document_model.dart';

import '../../services/verification_service.dart';

import '../widgets/verification_review_card.dart';

class ReviewDeclarationStep extends StatefulWidget {

  final VerificationApplicationModel application;

  final VerificationService verificationService;

  final Future<void> Function() onSubmit;

  final ValueChanged<bool> onBusyChanged;

  const ReviewDeclarationStep({

    super.key,

    required this.application,
    required this.verificationService,
    required this.onSubmit,
    required this.onBusyChanged,
  });

  @override
  State<ReviewDeclarationStep> createState() => _ReviewDeclarationStepState();
}

class _ReviewDeclarationStepState extends State<ReviewDeclarationStep> {

  static const Color green = Color(0xFF214D35);

  late VerificationApplicationModel _application;

  List<VerificationDocumentModel> _documents = [];

  bool _isLoading = true;

  bool _isSubmitting = false;

  bool _declarationAccepted = false;

  String? _errorMessage;

  @override
  void initState(){

    super.initState();

    _application = widget.application;

    _loadApplication();
  }

  // fetch lates application form backend 

  Future<void> _loadApplication() async {

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {

      final result = await widget.verificationService.getApplication();

      if(!mounted) return;

      final application = result.application;

      if(application == null || application.id != widget.application.id || application.status != 'draft'){

        throw Exception(
          'Application is no longer editable',
        );
      }

      setState(() {
        _application = application;
        _documents = result.documents;
      });


    } catch (e) {
      
      if(!mounted) return;

      setState(() {
        _errorMessage = e.toString();
      });

    } finally  {

      if(mounted){

        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // format nullable values 

  String _display(dynamic value){

    if(value == null || value.toString().trim().isEmpty){
      return 'Not provided';
    }

    return value.toString();
  }

  // convert full_time into Full Time \

  String _formatLabel(dynamic value){

    if(value == null || value.toString().trim().isEmpty){

      return 'Not Provided';

    }
    
    return value
            .toString()
            .replaceAll('_', ' ')
            .split(' ')
            .where((word) => word.isNotEmpty)
            .map((word) => word[0].toUpperCase() + word.substring(1))
            .join(' ');
  }

  // format file size 

  String _formatFileSize(int bytes){

    if(bytes >= 1024 * 1024){
     return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB'; 
    }

    return '${(bytes / 1024).toStringAsFixed(1)} KB';
  }

  // final submission 

  Future<void> _submitApplication() async {

    if(_isSubmitting || !_declarationAccepted){
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    widget.onBusyChanged(true);

    try {

      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,

        builder: (context) => AlertDialog(

          title: const Text(
            'Submit Application ?',
          ),

          content: const Text(
            'Please ensure all the information and '
            'documents provided are correct.\n\n'
            'You cannot edit your application while '
            'it is under review.',
          ),

          actions: [
            TextButton(
              onPressed: (){

                Navigator.pop(context, false);
              }, 
              child: const Text('Cancel'),
            ),

            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: green,
                foregroundColor: Colors.white,
              ),
              onPressed: (){
                Navigator.pop(context, true);
              }, 
              child: const Text('Submit'),
            ),
          ],
        ),
      );

      if(!mounted || confirmed != true){

        return;

      }
      await widget.onSubmit();

    } catch (e) {

      if(!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: green,
        ),
      );
    } finally {

      if(mounted){
        setState(() {
          _isSubmitting = false;
        });

        widget.onBusyChanged(false);
      }
    }
  }

  // upload documents section 

  Widget _buildDocuments() {

    return Container(

      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.grey.shade200,
        ),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          
          const Row(
            children: [
              Icon(
                Icons.folder_copy_outlined,
                color: green,
              ),

              SizedBox(width: 10,),

              Text(
                'Uploaded Documents',
                style: TextStyle(
                  color: green,
                  fontSize: 17,
                  fontWeight: FontWeight.bold
                ),
              ),
            ],
          ),

          const Divider(),

          Text(
            '${_documents.length} documents uploaded',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 10,),

          if(_documents.isEmpty)

            const Text('No documents uploaded'),
          
          ..._documents.map(
            (document) => ListTile(

              contentPadding: EdgeInsets.zero,

              leading: const Icon(
                Icons.check_circle,
                color: green,
              ),

              title: Text(
                _formatLabel(document.documentType),
                style: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                ),
              ),

              subtitle: Text(
                document.originalName,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),

              trailing: Text(
                _formatFileSize(document.fileSize),
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );

  }

  
  Widget _buildDeclaration() {

    return Container(
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: const Color(0xFFE8EFE4),
        borderRadius: BorderRadius.circular(16),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,

        children: [

          const Text(
            'Declaration',
            style: TextStyle(
              color: green,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            'I hereby declare that:',
            style: TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 10),

          const Text(
            '1. All information provided in this '
            'application is true and accurate.\n\n'

            '2. The documents submitted are genuine '
            'and valid to the best of my knowledge.\n\n'

            '3. I have lawful ownership or authorization '
            'to cultivate the agricultural land declared.\n\n'

            '4. I authorize StockFarm to review the '
            'submitted information and documents for '
            'farmer verification purposes.\n\n'

            '5. I understand that false or misleading '
            'information may result in rejection or '
            'suspension of my account.',

            style: TextStyle(
              fontSize: 13,
              height: 1.5,
            ),
          ),

          const Divider(),

          CheckboxListTile(
            contentPadding: EdgeInsets.zero,

            controlAffinity:
                ListTileControlAffinity.leading,

            activeColor: green,

            value: _declarationAccepted,

            onChanged: _isSubmitting
                ? null
                : (value) {
                    setState(() {
                      _declarationAccepted =
                          value ?? false;
                    });
                  },

            title: const Text(
              'I have read and agree to the declaration.',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {

    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: green,
        ),
      );
    }

    if (_errorMessage != null) {

      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: Colors.red,
              ),

              const SizedBox(height: 12),

              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 12),

              ElevatedButton(
                onPressed: _loadApplication,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),

      children: [

        const Text(
          'Review & Declaration',

          style: TextStyle(
            color: green,
            fontSize: 25,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          'Please review all your information before '
          'submitting your verification application.',

          style: TextStyle(
            color: Colors.grey.shade700,
            fontSize: 14,
          ),
        ),

        const SizedBox(height: 24),

        // Personal Information

        VerificationReviewCard(
          title: 'Personal Information',
          icon: Icons.person_outline,

          detials: {
            'Full Name':
                _display(_application.fullName),

            'Residential Address':
                _display(_application.residentialAddress),

            'Village':
                _display(_application.village),

            'District':
                _display(_application.district),

            'State':
                _display(_application.state),

            'PIN Code':
                _display(_application.pincode),

            'Identity Proof':
                _formatLabel(
                  _application.identityProofType,
                ),
          },
        ),

        // Farming Information

        VerificationReviewCard(
          title: 'Farming Information',
          icon: Icons.agriculture_outlined,

          detials: {
            'Experience':
                '${_display(_application.farmingExperience)} years',

            'Occupation':
                _formatLabel(
                  _application.farmingOccupation,
                ),

            'Farmer Category':
                _formatLabel(
                  _application.farmerCategory,
                ),

            'Major Crops':
                _display(_application.majorCrops),

            'Farming Practice':
                _formatLabel(
                  _application.farmingPractice,
                ),

            'Description':
                _display(
                  _application.farmingDescription,
                ),
          },
        ),

        // Land Information

        VerificationReviewCard(
          title: 'Land Information',
          icon: Icons.landscape_outlined,

          detials: {
            'Number of Fields':
                _display(_application.numberOfFields),

            'Total Land Area':
                '${_display(_application.totalLandArea)} '
                '${_display(_application.landAreaUnit)}',

            'Ownership':
                _formatLabel(
                  _application.landOwnershipType,
                ),

            'Village':
                _display(_application.landVillage),

            'District':
                _display(_application.landDistrict),

            'State':
                _display(_application.landState),

            'Latitude':
                _display(_application.latitude),

            'Longitude':
                _display(_application.longitude),
          },
        ),

        _buildDocuments(),

        _buildDeclaration(),

        const SizedBox(height: 20),

        Container(
          padding: const EdgeInsets.all(14),

          decoration: BoxDecoration(
            color: Colors.orange.shade50,
            borderRadius: BorderRadius.circular(12),
          ),

          child: const Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [

              Icon(
                Icons.info_outline,
                color: Colors.orange,
              ),

              SizedBox(width: 10),

              Expanded(
                child: Text(
                  'Once submitted, your application '
                  'will be reviewed by the StockFarm '
                  'verification team. You cannot make '
                  'changes while it is under review.',

                  style: TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        SizedBox(
          width: double.infinity,
          height: 54,

          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: green,
              foregroundColor: Colors.white,

              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),

            onPressed:
                !_declarationAccepted || _isSubmitting
                    ? null
                    : _submitApplication,

            child: _isSubmitting

                ? const SizedBox(
                    width: 22,
                    height: 22,

                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )

                : const Text(
                    'Submit Application',

                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),

        const SizedBox(height: 16),
      ],
    );
  }
}