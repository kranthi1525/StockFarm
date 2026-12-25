import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/verification_text_field.dart';
import '../../models/verification_application_model.dart';

class PersonalInformationStep extends StatefulWidget{

  final VerificationApplicationModel application;

  final Future<void> Function(
    Map<String, dynamic> data,
  ) onSave;

  const PersonalInformationStep({
    super.key,
    required this.application,
    required this.onSave,
  });

  @override
  State<PersonalInformationStep> createState () => _personalInformationStepState();
}

class _personalInformationStepState extends State<PersonalInformationStep> {

  final _formKey = GlobalKey<FormState>();


  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late final TextEditingController _villageController;
  late final TextEditingController _districtController;
  late final TextEditingController _stateController;
  late final TextEditingController _pincodeController;

  String? _identityProofType;

  bool _isSaving = false;

  final Map<String, String> _identityProofOptions = {
    'voter_id': 'Voter Id',
    'driving_license': 'Driving Licence',
    'passport' : 'Passport',
    'other' : 'Other'
  };

  @override
  void initState(){
    super.initState();

    final application = widget.application;

    _nameController = TextEditingController(
      text: application.fullName ?? '',
    );

    _addressController = TextEditingController(
      text: application.residentialAddress ?? '',
    );

     _villageController = TextEditingController(
      text: application.village ?? '',
    );

    _districtController = TextEditingController(
      text: application.district ?? '',
    );

    _stateController = TextEditingController(
      text: application.state ?? '',
    );

    _pincodeController = TextEditingController(
      text: application.pincode ?? '',
    );

    _identityProofType = _identityProofOptions.containsKey(
      application.identityProofType,
    ) ? application.identityProofType : null;
  }

  String? _validateText (

    String? value,
    String label, {
      int minLength = 2,
      int maxLength = 100,
    }
  ) {

    final text = value?.trim() ?? '';

    if(text.length < minLength){
      return 'Enter a valid $label';
    }

    if(text.length > maxLength){
      return '$label is too long';
    }

    return null;
  }

  Future<void> _saveInformation() async {

    if(_isSaving) return;

    if(!_formKey.currentState!.validate()){
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
    });

    final data = <String, dynamic> {
      'full_name' : _nameController.text.trim(),
      'residential_address': _addressController.text.trim(),
      'village': _villageController.text.trim(),
      'district': _districtController.text.trim(),
      'state': _stateController.text.trim(),
      'pincode': _pincodeController.text.trim(),
      'identity_proof_type': _identityProofType,

    };

    try {

      await widget.onSave(data);
    } catch(e){

      if(!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()),),
      );
    } finally {

      if(!mounted){
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _villageController.dispose();
    _districtController.dispose();
    _stateController.dispose();
    _pincodeController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context){

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),

        children: [
          const Text(
            'Personal Information',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: Color(0xFF214D35),
            ),
          ),

          const SizedBox(height: 8,),

          const Text('Enter you identity and residential details',),

          const SizedBox(height: 24,),

          VerificationTextField(
            label: 'Full Name', 
            controller: _nameController,
            validator: (value) => _validateText(value, 'name'),
          ),

          VerificationTextField(
            label: 'Residential Address', 
            controller: _addressController,
            maxLines: 3,
            validator: (value) => _validateText(
              value, 
              'address',
              minLength: 5,
              maxLength: 1000,
            ),
          ),
          VerificationTextField(
            label: 'Village', 
            controller: _villageController,
            validator: (value) => _validateText(value, 'village'),
          ),

          VerificationTextField(
            label: 'District', 
            controller: _districtController,
            validator: (value)=> _validateText(value, 'district'),
          ),

          VerificationTextField(
            label: 'State', 
            controller: _stateController,
            validator: (value) => _validateText(value, 'state'),
          ),

          VerificationTextField(
            label: 'PIN Code', 
            controller: _pincodeController,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(6),
            ],

            validator: (value){
              if (!RegExp(r'^[1-9][0-9]{5}$')
                  .hasMatch(value?.trim() ?? '')) {
                return 'Enter a valid 6-digit PIN code';
              }

              return null;
            },
          ),

          DropdownButtonFormField(
            initialValue: _identityProofType,

            decoration: InputDecoration(
              labelText: 'Identity Proof Type',
              border: OutlineInputBorder(
                borderRadius:  BorderRadius.circular(12),
              ),
            ),

            items: _identityProofOptions.entries.map((entry){
              return DropdownMenuItem<String> (
                value: entry.key,
                child: Text(entry.value),
              );
            }).toList(),

            onChanged: (value){
              setState(() {
                _identityProofType = value;
              });
            },

            validator: (value){
              if(value == null){
                return 'Select an identity proof type';
              }
              return null;
            },
          ),

          const SizedBox(height: 28,),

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
          )
        ],
      ),
    );
  }

}