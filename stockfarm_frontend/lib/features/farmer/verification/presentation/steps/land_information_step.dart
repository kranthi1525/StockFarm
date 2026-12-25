import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets/verification_dropdown.dart';
import '../widgets/verification_text_field.dart';

import '../../models/verification_application_model.dart';

class LandInformationStep extends StatefulWidget {

  final VerificationApplicationModel application;

  final Future<void> Function(Map<String, dynamic> data) onSave;

  const LandInformationStep({
    super.key,
    required this.application,
    required this.onSave,
  });

  @override
  State<LandInformationStep> createState() => _LandInformationStepState();
}

class _LandInformationStepState extends State<LandInformationStep> {

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _fieldsController;
  late final TextEditingController _areaController;
  
  late final TextEditingController _villageController;
  late final TextEditingController _districtController;
  late final TextEditingController _stateController;

  late final TextEditingController _latitudeController;
  late final TextEditingController _longitudeController;

  String? _landAreaUnit;
  String? _ownershipType;

  bool _isSaving = false;

  final Map<String, String> _areaUnitOptions ={
    'acre' : 'Acre',
    'hectare' : 'Hectare',
  };

  final Map<String, String> _ownershipOptions = {
    'owned' : 'Owned Land',
    'leased':'Leased Land',
    'mixed': 'Owned and Leased Land',
    'other': 'Other',
  };

  @override
  void initState(){

    super.initState();
    
    final application = widget.application;

     _fieldsController = TextEditingController(
      text: application.numberOfFields?.toString() ?? '',
    );

    _areaController = TextEditingController(
      text: application.totalLandArea?.toString() ?? '',
    );

    _villageController = TextEditingController(
      text: application.landVillage ?? '',
    );

    _districtController = TextEditingController(
      text: application.landDistrict ?? '',
    );

    _stateController = TextEditingController(
      text: application.landState ?? '',
    );

    _latitudeController = TextEditingController(
      text: application.latitude?.toString() ?? '',
    );

    _longitudeController = TextEditingController(
      text: application.longitude?.toString() ?? '',
    );

    _landAreaUnit = application.landAreaUnit;
    _ownershipType = application.landOwnershipType;

  }

  // commont text validation 

  String? _validateLocation(
    String? value,
    String? label,
  ){
    final text = value?.trim() ?? '';

    if(text.length < 2 || text.length > 100){
      return 'Enter a valid $label';
    }
    return null;
  }

    // Coordinate validation

  String? _validateCoordinate(
    String? value, {
    required double min,
    required double max,
    required TextEditingController otherController,
  }) {

    final text = value?.trim() ?? '';

    if (text.isEmpty) {

      if (otherController.text.trim().isNotEmpty) {
        return 'Enter both latitude and longitude';
      }

      return null;
    }

    final coordinate = double.tryParse(text);

    if (coordinate == null ||
        !coordinate.isFinite ||
        coordinate < min ||
        coordinate > max) {

      return 'Enter a value between $min and $max';
    }

    return null;
  }

  // save Land information 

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

      'number_of_fields' : int.parse(_fieldsController.text.trim()),
      'total_land_area': double.parse(_areaController.text.trim()),
      'land_area_unit': _landAreaUnit,
      'land_ownership_type': _ownershipType,
      'land_village': _villageController.text.trim(),
      'land_district': _districtController.text.trim(),
      'land_state': _stateController.text.trim(),
      'latitude': double.tryParse(_latitudeController.text.trim()),
      'longitude': double.tryParse(_longitudeController.text.trim()),
    };

    try {

      await widget.onSave(data);

    } catch (e){

      if(!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()),),
      );

    } finally {

      if(mounted){
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  void dispose(){

    _fieldsController.dispose();
    _areaController.dispose();

    _villageController.dispose();
    _districtController.dispose();
    _stateController.dispose();

    _latitudeController.dispose();
    _longitudeController.dispose();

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
            'Land Information',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: Color(0xFF214D35),
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Provide details about your agricultural '
            'land and its location.',
          ),

          const SizedBox(height: 24),

          // number of fields 

          VerificationTextField(
            label: 'Number of Fields', 
            controller: _fieldsController,
            keyboardType: TextInputType.number,

                        inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(5),
            ],

            validator: (value) {

              final fields = int.tryParse(
                value?.trim() ?? '',
              );

              if (fields == null ||
                  fields < 1 ||
                  fields > 10000) {

                return 'Enter between 1 and 10000 fields';
              }

              return null;
            },

          ),

           VerificationTextField(
            label: 'Total Land Area',
            controller: _areaController,
            hint: 'Example: 5.5',

            keyboardType:
                const TextInputType.numberWithOptions(
              decimal: true,
            ),

            validator: (value) {

              final text = value?.trim() ?? '';

              final area = double.tryParse(text);

              if (area == null ||
                  !area.isFinite ||
                  area < 0.0001 ||
                  area > 99999999.9999) {

                return 'Enter a valid positive land area';
              }

              if (!RegExp(
                r'^\d+(\.\d{1,4})?$',
              ).hasMatch(text)) {

                return 'Use up to 4 decimal places';
              }

              return null;
            },
          ),

             // Area unit

          VerificationDropdown(
            label: 'Land Area Unit',
            value: _landAreaUnit,
            options: _areaUnitOptions,

            onChanged: (value) {
              setState(() {
                _landAreaUnit = value;
              });
            },
          ),

          // ovnership type 

          VerificationDropdown(
            label: 'Land Ownershop Type', 
            value: _ownershipType, 
            options: _ownershipOptions, 
            onChanged: (value){
              setState(() {
                _ownershipType = value;
              });
            },
            
          ),

          // conditional ownership information 

          if(_ownershipType == 'leased' || _ownershipType == 'mixed' || widget.application.farmerCategory == 'tenant' || widget.application.farmerCategory == 'leaseholder')
            Container(
              margin: const EdgeInsets.only(bottom: 20),
              padding:  const EdgeInsets.all(14),
              
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1D6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                crossAxisAlignment:CrossAxisAlignment.start,

                children: [
                  Icon(Icons.info_outline, color: Colors.orange,),

                  Expanded(
                    child: Text(
                      'A lease agreement will be required'
                      'during the document verification',
                    ),
                  ),
                ],
              ),
            ),

            const Text(
              'Land Location',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

          VerificationTextField(
            label: 'Land Village',
            controller: _villageController,

            validator: (value) =>
                _validateLocation(value, 'village'),
          ),

          VerificationTextField(
            label: 'Land District',
            controller: _districtController,

            validator: (value) =>
                _validateLocation(value, 'district'),
          ),

           VerificationTextField(
            label: 'Land State',
            controller: _stateController,

            validator: (value) =>
                _validateLocation(value, 'state'),
          ),

          const SizedBox(height: 10),

          const Text(
            'Geographic Coordinates (Optional)',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'You can leave both fields empty '
            'if the coordinates are unavailable.',
          ),

          const SizedBox(height: 16),

          VerificationTextField(
            label: 'Latitude',
            controller: _latitudeController,

            keyboardType:
                const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),

            validator: (value) =>
                _validateCoordinate(
              value,
              min: -90,
              max: 90,
              otherController: _longitudeController,
            ),
          ),

          VerificationTextField(
            label: 'Longitude',
            controller: _longitudeController,

            keyboardType:
                const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),

            validator: (value) =>
                _validateCoordinate(
              value,
              min: -180,
              max: 180,
              otherController: _latitudeController,
            ),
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
          )
        ],
      ),
    );
  }
}