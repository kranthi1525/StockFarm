import 'package:flutter/material.dart';

class VerificationDropdown extends StatelessWidget {

  final String label;
  final String? value;
  final Map<String, String> options;
  final ValueChanged<String?>? onChanged;

  const VerificationDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context){

    return Padding(
      padding: const EdgeInsetsGeometry.only(bottom: 18),
      child: DropdownButtonFormField(
        initialValue: options.containsKey(value)? value : null,

        isDense:  true,
        decoration: InputDecoration(
          labelText: label,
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

        onChanged: onChanged,

        validator: (value) {
           if (value == null) {
            return 'Please select $label';
          }

          return null;
        },
      
      ),
      
    );
  }
}