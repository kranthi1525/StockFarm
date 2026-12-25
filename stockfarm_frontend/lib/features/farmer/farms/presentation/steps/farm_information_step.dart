import 'package:flutter/material.dart';

import 'package:flutter/services.dart';

import '../../models/farm_model.dart';

class FarmInformationStep extends StatefulWidget {

  final FarmModel? farm;

  final bool isSaving;

  final Future<void> Function(Map<String, dynamic>) onSave;

  const FarmInformationStep({

    super.key,
    this.farm,
    required this.isSaving,
    required this.onSave,
  });

  @override
  State<FarmInformationStep> createState() => _FarmInformationStepState();
}

class _FarmInformationStepState extends State<FarmInformationStep> {

  final _formKey = GlobalKey<FormState>();

  static const green = Color(0xFF214D35);

  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _area;
  late final TextEditingController _soil;
  late final TextEditingController _irrigation;
  late final TextEditingController _village;
  late final TextEditingController _district;
  late final TextEditingController _state;
  late final TextEditingController _pincode;
  late final TextEditingController _latitude;
  late final TextEditingController _longitude;

  late String _areaUnit;
  late String _ownershipType;

  @override
  void initState(){

    super.initState();

    final farm = widget.farm;

     _name = TextEditingController(
      text: farm?.farmName ?? '',
    );

    _description = TextEditingController(
      text: farm?.description ?? '',
    );

    _area = TextEditingController(
      text: farm?.landArea.toString() ?? '',
    );

    _soil = TextEditingController(
      text: farm?.soilType ?? '',
    );

    _irrigation = TextEditingController(
      text: farm?.irrigationType ?? '',
    );

    _village = TextEditingController(
      text: farm?.village ?? '',
    );

    _district = TextEditingController(
      text: farm?.district ?? '',
    );

    _state = TextEditingController(
      text: farm?.state ?? '',
    );

    _pincode = TextEditingController(
      text: farm?.pincode ?? '',
    );

    _latitude = TextEditingController(
      text: farm?.latitude?.toString() ?? '',
    );

    _longitude = TextEditingController(
      text: farm?.longitude?.toString() ?? '',
    );

    _areaUnit = farm?.landAreaUnit ?? 'acre';

    _ownershipType = farm?.ownershipType ?? 'owned';
  }

  @override
  void dispose(){

    _name.dispose();
    _description.dispose();
    _area.dispose();
    _soil.dispose();
    _irrigation.dispose();
    _village.dispose();
    _district.dispose();
    _state.dispose();
    _pincode.dispose();
    _latitude.dispose();
    _longitude.dispose();

    super.dispose();
  }

  String? _optionalValue(
    TextEditingController controller,
  ) {

    final value = controller.text.trim();
    
    return value.isEmpty ? null : value;

  }

  Future<void> _save() async{

    if(widget.isSaving) return;

    if(!_formKey.currentState!.validate()){
      return;
    }

    final data = <String, dynamic>{
      'farm_name': _name.text.trim(),
      'description': _optionalValue(_description),
      'land_area': double.parse(_area.text.trim()),
      'land_area_unit': _areaUnit,
      'ownership_type': _ownershipType,
      'soil_type': _optionalValue(_soil),
      'irrigation_type': _optionalValue(_irrigation),
      'village': _village.text.trim(),
      'district': _district.text.trim(),
      'state': _state.text.trim(),
      'pincode': _pincode.text.trim(),
      'latitude': double.tryParse(_latitude.text.trim(),),
      'longitude': double.tryParse(_longitude.text.trim(),),
    };

    await widget.onSave(data);
  }

  Widget _heading(String title){
    return Padding(
      padding: const EdgeInsets.only(
        top: 12,
        bottom: 16,
      ),
      child: Text(
        title,
        style: const TextStyle(
          color: green,
          fontSize: 19,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    bool requiredField = false,
    int maxlength = 100,
    int maxLines = 1,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        enabled: !widget.isSaving,
        maxLines: maxLines,
        maxLength: maxlength,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        decoration: InputDecoration(
          labelText: requiredField ? '$label *' : label,
          filled: true,
          fillColor: Colors.white,
          counterText: '',
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        validator: validator ?? (value){

          final text = value?.trim() ?? '';
          if(requiredField && text.length < 1){
            return 'Enter valid $label';
          }

          return null;
        },
      ),
    );
  }

  Widget _dropdown({

    required String label,
    required String value,
    required Map<String, String> options,
    required ValueChanged<String?> onchnaged,
  }) {

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField(
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),

        items: options.entries.map((entry){
          return DropdownMenuItem<String>(
            value: entry.key,
            child: Text(entry.value),
          );
        }).toList(), 
        onChanged: widget.isSaving ? null : onchnaged,
      ),
    );
  }

  String? _validateCoordinate({
    required String? value,
    required bool latitude,
  }) {
    final text = value?.trim() ?? '';

    final other = latitude
        ? _longitude.text.trim()
        : _latitude.text.trim();

    if (text.isEmpty && other.isEmpty) {
      return null;
    }

    if (text.isEmpty) {
      return 'Both coordinates are required';
    }

    final number = double.tryParse(text);
    final limit = latitude ? 90.0 : 180.0;

    if (number == null ||
        !number.isFinite ||
        number < -limit ||
        number > limit) {
      return 'Invalid coordinate';
    }

    return null;
  }

  @override
  Widget build(BuildContext context){

    return Form(
      key: _formKey,

      child: Column(

        crossAxisAlignment: CrossAxisAlignment.start,

        children: [
          _heading('Basic Farm information'),

          _field(
            label: 'Farm Name', 
            controller: _name,
            requiredField: true,
            maxlength: 150,  
          ),

          _field(
            label: 'Farmer Description', 
            controller: _description,
            maxLines: 4,
            maxlength: 2000,
          ),

          _heading('Land Information'),

          _field(
            label: 'Land Area', 
            controller: _area,
            requiredField: true,
            maxlength: 13,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true
            ),

            validator: (value){
              final area = double.tryParse(value?.trim() ?? '');

              if(area == null || !area.isFinite || area < 0.0001 || area >  99999999.9999){
                return 'Enter a valid land area';
              }

              return null;
            } ,
          ),

          _dropdown(
            label: 'Area Unit',
            value: _areaUnit,
            options: const {
              'acre': 'Acre',
              'hectare': 'Hectare',
            },
            onchnaged: (value) {
              setState(() {
                _areaUnit = value!;
              });
            },
          ),

          _dropdown(
            label: 'Ownership Type',
            value: _ownershipType,
            options: const {
              'owned': 'Owned',
              'leased': 'Leased',
              'mixed': 'Mixed',
              'other': 'Other',
            },
            onchnaged: (value) {
              setState(() {
                _ownershipType = value!;
              });
            },
          ),

          _field(
            label: 'Soil Type',
            controller: _soil,
          ),

          _field(
            label: 'Irrigation Type',
            controller: _irrigation,
          ),

          _heading('Farm Location'),

          _field(
            label: 'Village',
            controller: _village,
            requiredField: true,
          ),

          _field(
            label: 'District',
            controller: _district,
            requiredField: true,
          ),

          _field(
            label: 'State',
            controller: _state,
            requiredField: true,
          ),

          _field(
            label: 'PIN Code',
            controller: _pincode,
            requiredField: true,
            maxlength: 6,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
            ],
            validator: (value) {
              if (!RegExp(r'^[1-9][0-9]{5}$')
                  .hasMatch(value?.trim() ?? '')) {
                return 'Enter a valid PIN code';
              }

              return null;
            },
          ),

          _heading('GPS Coordinates (Optional)'),

          _field(
            label: 'Latitude',
            controller: _latitude,
            keyboardType:
                const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            validator: (value) =>
                _validateCoordinate(
              value: value,
              latitude: true,
            ),
          ),

          _field(
            label: 'Longitude',
            controller: _longitude,
            keyboardType:
                const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            validator: (value) =>
                _validateCoordinate(
              value: value,
              latitude: false,
            ),
          ),

          const SizedBox(height: 10,),

          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: widget.isSaving ? null : _save,
              style: ElevatedButton.styleFrom(
                backgroundColor: green,
                foregroundColor: Colors.white,
              ), 
              child: widget.isSaving ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                ),
              ) : const Text('Save & Continue'),
            ),
          ),
        ],
      ),
    );
  }
}