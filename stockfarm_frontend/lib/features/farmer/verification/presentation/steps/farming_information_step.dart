import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';

import '../../models/verification_application_model.dart';

import '../widgets/verification_dropdown.dart';
import '../widgets/verification_text_field.dart';

class FarmingInformationStep extends StatefulWidget{

  final VerificationApplicationModel application;

  final Future<void> Function(
    Map<String, dynamic> data,
  )onSave;

  const FarmingInformationStep({
    super.key,
    required this.application,
    required this.onSave,
  });

  @override
  State<FarmingInformationStep> createState() => _FarmingInformationStepState();
}

class _FarmingInformationStepState extends State<FarmingInformationStep> {

  final _formkey = GlobalKey<FormState>();

  late final TextEditingController _experienceController;
  late final TextEditingController _cropsController ;
  late final TextEditingController _descriptionController;

  String? _farmingOccupation;
  String? _farmerCategory;
  String? _farmingPractice;

  bool _isSaving = false;

  final Map<String, String> _occupationOptions = {
    'full_time' : 'Full-time Farmer',
    'part_time': 'Part-time Farmer',
  };

  final Map<String, String> _categoryOptions = {
    'owner': 'Land Owner',
    'tenant': 'Tenant Farmer',
    'leaseholder': 'Leaseholder',
    'other': 'Other',
  };

  final Map<String, String> _practiceOptions = {
    'conventional': 'Conventional Farming',
    'organic': 'Organic Farming',
    'mixed': 'Mixed Farming',
  };

  @override
  void initState() {

    super.initState();

    final application = widget.application;

    _experienceController = TextEditingController(
      text: application.farmingExperience?.toString()?? '',
    );

    _cropsController = TextEditingController(
      text: application.majorCrops ?? '',
    );

    _descriptionController = TextEditingController(
      text: application.farmingDescription ?? '',
    );

    _farmingOccupation = application.farmingOccupation;
    _farmerCategory = application.farmerCategory;
    _farmingPractice = application.farmingPractice;
  }

  Future<void> _saveInformation() async {

    if(_isSaving) return;

    if(!_formkey.currentState!.validate()){
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
    });

    final data = <String, dynamic>{

      'farming_experience':
          int.parse(_experienceController.text.trim()),

      'farming_occupation': _farmingOccupation,

      'farmer_category': _farmerCategory,

      'major_crops': _cropsController.text.trim(),

      'farming_practice': _farmingPractice,

      'farming_description':
          _descriptionController.text.trim(),
    };

    try {

      await widget.onSave(data);
    } catch(e){

      if(!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }finally {

      if(mounted){
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  void dispose() {

    _experienceController.dispose();
    _cropsController.dispose();
    _descriptionController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context){

    return Form(
      key: _formkey,

      child: ListView(
        padding: const EdgeInsets.all(20),

        children: [

           const Text(
            'Farming Information',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: Color(0xFF214D35),
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Tell us about your farming experience '
            'and agricultural activities.',
          ),

          const SizedBox(height: 24),

          VerificationTextField(
            label: 'Farming Experience (Years)',
            controller: _experienceController,
            keyboardType: TextInputType.number,

            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],

            validator: (value) {

              final experience = int.tryParse(
                value?.trim() ?? '',
              );

              if (experience == null ||
                  experience < 0 ||
                  experience > 100) {

                return 'Enter experience between 0 and 100';
              }

              return null;
            },
          ),

          // farming occupation 

          VerificationDropdown(
            label: 'Farming Occupation', 
            value: _farmingOccupation, 
            options: _occupationOptions, 
            onChanged: (value){
              setState(() {
                _farmingOccupation = value;
              });
            },
          ),

          // farmer category 

          VerificationDropdown(
            label: 'Farmer Category', 
            value: _farmerCategory, 
            options: _categoryOptions, 
            onChanged: (value){
              setState(() {
                _farmerCategory = value;
              });
            },
          ),

          // major crops 

          VerificationTextField(
            label: 'Major Crops', 
            hint: 'Rice, Maize, vegetables',
            controller: _cropsController,
            maxLines: 2,

            validator: (value){

              final text = value?.trim() ?? '';

              if(text.length < 2 || text.length > 500){
                return 'Enter between 2 and 500 characters';
              }
              return null;
            },
            
          ),

           VerificationDropdown(
            label: 'Farming Practice',
            value: _farmingPractice,
            options: _practiceOptions,

            onChanged: (value) {
              setState(() {
                _farmingPractice = value;
              });
            },
          ),

          // Farming description

          VerificationTextField(
            label: 'Farming Description',
            hint: 'Describe your agricultural activities',
            controller: _descriptionController,
            maxLines: 4,

            validator: (value) {

              final text = value?.trim() ?? '';

              if (text.length < 5 ||
                  text.length > 2000) {

                return 'Enter between 5 and 2000 characters';
              }

              return null;
            },
          ),

          const SizedBox(height: 10),

          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: _isSaving ? null : _saveInformation,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF214D35),
                foregroundColor: Colors.white,
              ),
              child: _isSaving ? const SizedBox(
                height: 22,
                width: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              ) : const Text('Save & Continue'),
            ),
          ),

        ],
      ),
    );
  }
}
