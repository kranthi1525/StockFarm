import 'package:flutter/material.dart';

import '../../models/farm_details_model.dart';
import '../../services/farm_service.dart';

import '../steps/farm_information_step.dart';
import '../steps/farm_documents_step.dart';
import '../steps/farm_review_step.dart';

class FarmRegistrationPage extends StatefulWidget{

  final FarmService service;
  final FarmDetailsModel? initialDetails;

  const FarmRegistrationPage({
    super.key,
    required this.service,
    this.initialDetails,
  });

  @override 
  State<FarmRegistrationPage> createState() => _FarmRegistrationPageState();
}

class _FarmRegistrationPageState extends State<FarmRegistrationPage>{

  static const green = Color(0xFF214D35);
  static const cream = Color(0xFFF7F7EE);

  final ScrollController _scrollController = ScrollController();

  int _currentStep = 0;

  int? _farmId;

  FarmDetailsModel? _details;

  bool _isSaving = false;
  bool _isDocumentBusy = false;
  bool _isSubmitting = false;

  bool get _isBusy => _isSaving || _isDocumentBusy || _isSubmitting;

  @override
  void initState(){

    super.initState();

    _details = widget.initialDetails;
    _farmId = _details?.farm.id;
  }

  @override
  void dispose(){
    _scrollController.dispose();
    super.dispose();
  }

  void _message(String message){
    if(!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _goToStep(int step){

    if(!mounted) return;

    setState(() {
      _currentStep = step;
    });

    if(_scrollController.hasClients){
      _scrollController.jumpTo(0);
    }
  }

  Future<void> _refreshDetails() async {

    if(_farmId == null) return ;

    final details = await widget.service.getFarm(farmId: _farmId!);

    if(!mounted) return;

    setState(() {
      _details = details;
    });
  }
  

  Future<void> _saveInformation(
    Map<String, dynamic> data,
  ) async {

    if(_isBusy) return;
    
    setState(() {
      _isSaving = true;
    });

    try {

      if(_farmId == null){
        _farmId = await widget.service.createFarm(data: data);
      } else {
        await widget.service.updateFarm(farmId: _farmId!, data: data);
      }

      await _refreshDetails();

      if(!mounted) return;

      if(_details?.isEditable != true){
        throw Exception(
          'This farm can no longer be edited',
        );
      }

      _goToStep(1);

      _message('Farm information saved');

    } catch (error) {

      _message(error.toString());

    } finally {

      if(mounted){
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _submitFarm() async {

    if(_isBusy || _farmId == null) return;

    setState(() {
      _isSubmitting = true;
    });

    try {

      await _refreshDetails();

      if(_details?.canSubmit != true){
        throw Exception(
          'Farm requirements are incomplete '
          'or the farm is no longer editable',
        );
      }

      await widget.service.submitFarm(farmId: _farmId!);

      if(!mounted) return;

      setState(() {
        _isSubmitting = false;
      });

      Navigator.pop(context, true);

    } catch(error) {

      _message(error.toString());

    } finally {

      if(mounted){
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  Widget _progress(){
    const labels = [
      'Information',
      'Documents',
      'Review',
    ];

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.all(16),

      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            
            children: [
              Text(
                'Step ${_currentStep + 1} of 3',
                style: const TextStyle(
                  color: green,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(labels[_currentStep]),
            ],
          ),

          const SizedBox(height: 12,),

          LinearProgressIndicator(
            value: (_currentStep + 1) / 3,
            color: green,
            backgroundColor:
                const Color(0xFFDCE5D9),
            minHeight: 6,
          ),
        ],
      ),
    );
  }

  Widget _buildStep(){
    switch (_currentStep) {
      case 0:
        return FarmInformationStep(
          farm: _details?.farm,
          isSaving: _isSaving,
          onSave: _saveInformation,
        );

      case 1:
        return FarmDocumentsStep(
          details: _details!,
          service: widget.service,
          onChanged: _refreshDetails,
          onContinue: () => _goToStep(2),
          onBusyChanged: (value) {
            if (mounted) {
              setState(() {
                _isDocumentBusy = value;
              });
            }
          },
        );

      case 2:
        return FarmReviewStep(
          details: _details!,
          isSubmitting: _isSubmitting,
          onSubmit: _submitFarm,
        );

      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context){

    return PopScope(
      canPop: !_isBusy,
      child: Scaffold(
        backgroundColor: cream,
        appBar: AppBar(
          backgroundColor: cream,
          title: Text(
            widget.initialDetails == null ? 'Register Farm' : 'Edit Farm', 
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              _progress(),

              Expanded(
                child: SingleChildScrollView(
                  controller:  _scrollController,
                  padding: const EdgeInsets.all(20),
                  child: _buildStep(),
                ),
              ),

              if (_currentStep > 0)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextButton.icon(
                    onPressed: _isBusy
                        ? null
                        : () => _goToStep(
                              _currentStep - 1,
                            ),
                    icon: const Icon(
                      Icons.arrow_back,
                    ),
                    label: const Text(
                      'Previous Step',
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}