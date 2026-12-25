import 'dart:io';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

import '../../services/crop_service.dart';
import '../widgets/crop_form_helpers.dart';

class AddCultivationUpdatePage extends StatefulWidget{

  final int cropId;
  final CropService service;

  const AddCultivationUpdatePage({
    super.key,
    required this.cropId,
    required this.service,
  });

  @override
  State<AddCultivationUpdatePage> createState() => _AddCultivationUpdatePageState();
}

class _AddCultivationUpdatePageState extends State<AddCultivationUpdatePage> {

  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  String _updateType = 'general';

  bool _includeProgress = false;

  double _progress = 0;

  bool _isSaving = false;

  PlatformFile? _selectedImage;

  final Map<String, String> _updateTypes = {
    'general': 'General Update',
    'planting': 'Planting',
    'irrigation': 'Irrigation',
    'fertilization': 'Fertilization',
    'pest_control': 'Pest Control',
    'growth': 'Crop Growth',
    'flowering': 'Flowering',
    'harvest_preparation': 'Harvest Preparation',
    'issue': 'Report an Issue',
  };

  @override
  void dispose(){

    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {

    try {

      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png'],
      );

      if(files == null || files.isEmpty || !mounted){
        return ;
      }

      if(files.length != 1){

        showCropMessage(
          context,
          'Select only one photograph',
          isError:  true,
        );
        return;
      }

      final file = files.first;

      if(file.path == null){
        throw Exception('Unable to access selected image');
      }

      final size = await File(file.path!).length();

      if(!mounted) return;

      if(size == 0 || size > 5 * 1024 * 1024){
        showCropMessage(
          context,
          'Image must be between 1 byte and 5 MB',
          isError:  true,
        );

        return;
      }

      setState(() {
        _selectedImage = file;
      });

    } catch (e) {

      if(!mounted) return;

      showCropMessage(
        context, 
        e.toString(),
        isError: true,
      );
    }
  }

  Future<void> _submitUpdate() async {

    if(_isSaving) return;

    if(!_formKey.currentState!.validate()){
      return;
    }

    FocusScope.of(context).unfocus();

    setState(() {
      _isSaving = true;
    });

    try {

      await widget.service.addCultivationUpdate(
        cropId: widget.cropId, 
        updateType: _updateType,
        title: _titleController.text.trim(), 
        description: _descriptionController.text.trim(),
        progressPercentage: _includeProgress ? _progress.round() : null,
        filePath: _selectedImage?.path,
        fileName: _selectedImage?.name,
      );

      if(!mounted) return;

      showCropMessage(
        context, 
        'Cultivation update published successfully',
      );

      setState(() {
        _isSaving = false;
      });

      Navigator.pop(context, true);
    } catch (e){

      if(!mounted) return;

      showCropMessage(
        context, 
        e.toString(),
        isError: true,
      );

    } finally {

      if(mounted){
        setState(() {
          _isSaving = false;
        });
      }
    }

  }

  Widget _buildImageSection() {

    return Column(
      crossAxisAlignment:  CrossAxisAlignment.start,

      children: [
        const Text(
          'Cultivation photograph (optional)',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),

        const SizedBox(height: 12,),

        if(_selectedImage != null ) ...[

          ClipRRect(
            borderRadius: BorderRadiusGeometry.circular(16),
            child: Image.file(
              File(_selectedImage!.path!),
              height: 200,
              width: double.infinity,
              fit: BoxFit.cover,

              errorBuilder: (context, error, stackTrace) {
                return const SizedBox(
                  height: 120,
                  child: Center(
                    child: Text('Unable to preview image'),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 8,),

          Row(
            children: [
              Expanded(
                child: Text(
                  _selectedImage!.name,
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              IconButton(
                onPressed: _isSaving ? null : (){
                  setState(() {
                    _selectedImage = null;
                  });
                }, 
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.red,
                ),
              ),
            ],
          ),
        ] else

        InkWell(
          onTap: _isSaving ? null : _pickImage,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius:  BorderRadius.circular(16),
              border: Border.all(
                color: Colors.grey.shade300,
              ),
            ),

            child: const Column(
              children: [
                Icon(
                  Icons.add_a_photo_outlined,
                  size: 36,
                  color: cropPrimaryColor,
                ),

                SizedBox(height: 12,),

                Text('Upload Photograph'),

                SizedBox(height: 6,),

                Text(
                  'JPG or PNG * maximum 5 MB',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        )
      ],
    );
  }

  @override 
  Widget build(BuildContext context){

    return PopScope(
      canPop:  _isSaving,
      child: Scaffold(
        backgroundColor: cropBackgroundColor,

        appBar: AppBar(
          title: const Text('Add Cultivation Update'),
          backgroundColor: cropBackgroundColor,
          automaticallyImplyLeading: !_isSaving,
        ),

        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),

            child: Form(
              key: _formKey,

              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,

                children: [

                  const Text(
                    'Share your crop progress',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                      color: cropPrimaryColor,
                    ),
                  ),

                  const SizedBox(height: 8,),

                  const Text(
                    'Keep customers informed about cultivation '
                    'activities and important developments.',
                  ),

                  const SizedBox(height: 24,),

                  DropdownButtonFormField<String>(
                    initialValue: _updateType, 
                    isExpanded: true,

                    decoration:  cropInputDecoration(
                      'Update Type',
                      icon: Icons.category_outlined,
                    ),

                    items: _updateTypes.entries.map((entry){
                      return DropdownMenuItem(
                        value: entry.key,
                        child: Text(entry.value),
                      );
                    }).toList(),

                    onChanged: _isSaving ? null :(value) {
                      if(value != null){
                        setState(() {
                          _updateType = value;
                        });
                      }
                    },
                  ),

                  const SizedBox(height: 18,),

                  TextFormField(
                    controller: _titleController,
                    enabled: !_isSaving,
                    maxLength: 150,

                    decoration: cropInputDecoration(
                      'Update Title',
                      hint: 'First irrigation completed',
                      icon: Icons.title,
                    ),

                    validator: (value){
                      if(value == null || value.trim().length < 3){
                        return 'Enter at least 3 characters';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 12,),

                  TextFormField(
                    controller: _descriptionController,
                    enabled: !_isSaving,
                    maxLines: 5,
                    maxLength: 2000,

                    decoration: cropInputDecoration(
                      'Description',
                      hint: 'Describe the cultivation activity',
                    ),

                    validator:  (value){

                      if(value == null || value.trim().length < 10){
                        return 'Enter at least 10 characters';
                      }

                      return null;
                    },

                    
                  ),

                  const SizedBox(height: 18,),

                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration:  BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                    ),

                    child: Column(
                      children: [
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Include Progress Percentage',
                          ),
                          subtitle: const Text(
                            'Optional farmer-reported estimate',
                          ),

                          value: _includeProgress,

                          onChanged: _isSaving
                              ? null
                              : (value) {
                                  setState(() {
                                    _includeProgress = value;
                                  });
                                },
                        ),

                        if(_includeProgress) ...[
                          Text(
                            '${_progress.round()}%',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: cropPrimaryColor,
                            ),
                          ),

                          Slider(
                            value: _progress,
                            min: 0,
                            max: 100,
                            divisions: 100,
                            activeColor: cropPrimaryColor,
                            label: '${_progress.round()}%', 
                            onChanged: _isSaving ? null : (value){
                              setState(() {
                                _progress = value;
                              });
                            },
                            
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  _buildImageSection(),

                  const SizedBox(height: 28),

                  SizedBox(
                    width: double.infinity,
                    height: 54,

                    child: ElevatedButton(
                      onPressed: _isSaving
                          ? null
                          : _submitUpdate,

                      style: ElevatedButton.styleFrom(
                        backgroundColor: cropPrimaryColor,
                        foregroundColor: Colors.white,
                      ),

                      child: _isSaving
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Publish Update'),
                    ),
                  ),

                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}