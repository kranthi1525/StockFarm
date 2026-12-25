import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class VerificationTextField extends StatelessWidget{

  final String label;
  final String? hint;
  final TextEditingController controller;
  final String? Function(String?)? validator;
  final TextInputType keyboardType;
  final int maxLines;
  final List<TextInputFormatter>? inputFormatters;

  const VerificationTextField({

    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.validator,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.inputFormatters,
  });

  @override
  Widget build(BuildContext context){

    return Padding(
      padding:  const EdgeInsetsGeometry.only(bottom: 18),
      child: TextFormField(
        controller: controller,
        validator: validator,
        keyboardType: keyboardType,
        maxLines: maxLines,
        inputFormatters: inputFormatters,

        decoration: InputDecoration(
          labelText: label,
          hintText:  hint,
          alignLabelWithHint: true,

          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}