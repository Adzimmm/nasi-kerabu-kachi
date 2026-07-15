import 'dart:async';
import 'dart:js_interop';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:web/web.dart' as web;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import 'package:nasi_kerabu_kachi_pos/models/menu_item.dart';
import 'package:nasi_kerabu_kachi_pos/providers/menu_provider.dart';
import 'package:nasi_kerabu_kachi_pos/theme/app_theme.dart';
import 'package:nasi_kerabu_kachi_pos/widgets/web_network_image.dart';

/// A dialog for adding a new menu item or editing an existing one.
class AddEditMenuItemDialog extends StatefulWidget {
  const AddEditMenuItemDialog({super.key, this.existingItem});

  final MenuItem? existingItem;

  static Future<void> show(BuildContext context, {MenuItem? existingItem}) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AddEditMenuItemDialog(existingItem: existingItem),
    );
  }

  @override
  State<AddEditMenuItemDialog> createState() => _AddEditMenuItemDialogState();
}

class _AddEditMenuItemDialogState extends State<AddEditMenuItemDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late String _selectedCategory;
  late bool _isAvailable;
  late String _imageUrl;

  Uint8List? _pickedImageBytes;
  bool _isSaving = false;
  double? _uploadProgress;

  bool get _isEditMode => widget.existingItem != null;

  @override
  void initState() {
    super.initState();
    _nameController =
        TextEditingController(text: widget.existingItem?.itemName ?? '');
    _priceController = TextEditingController(
      text: widget.existingItem != null
          ? widget.existingItem!.price.toStringAsFixed(2)
          : '',
    );
    _selectedCategory =
        widget.existingItem?.category ?? MenuItem.categoryNasi;
    _isAvailable = widget.existingItem?.isAvailable ?? true;
    _imageUrl = widget.existingItem?.imageUrl ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Image picking
  // ---------------------------------------------------------------------------

  Future<void> _pickImage() async {
    final input =
        web.document.createElement('input') as web.HTMLInputElement
          ..type = 'file'
          ..accept = 'image/*';

    final completer = Completer<Uint8List?>();

    input.addEventListener(
      'change',
      ((web.Event _) {
        final files = input.files;
        if (files == null || files.length == 0) {
          completer.complete(null);
          return;
        }
        final file = files.item(0)!;
        final reader = web.FileReader();
        reader.addEventListener(
          'load',
          ((web.Event _) {
            final bytes =
                (reader.result as JSArrayBuffer).toDart.asUint8List();
            completer.complete(bytes);
          }).toJS,
        );
        reader.readAsArrayBuffer(file);
      }).toJS,
    );

    input.click();

    final bytes = await completer.future;
    if (bytes != null && mounted) {
      Uint8List finalBytes;
      try {
        finalBytes = await _compressImage(bytes);
      } catch (e) {
        debugPrint('Image compression failed, using original: $e');
        finalBytes = bytes;
      }
      setState(() => _pickedImageBytes = finalBytes);
    }
  }

  Future<Uint8List> _compressImage(Uint8List original) async {
    const maxPx = 800;

    final blob = web.Blob([original.toJS].toJS);
    final url = web.URL.createObjectURL(blob);

    final img = web.HTMLImageElement();
    final loadDone = Completer<void>();
    img.addEventListener('load', ((web.Event _) => loadDone.complete()).toJS);
    img.src = url;
    await loadDone.future;

    var w = img.naturalWidth;
    var h = img.naturalHeight;
    if (w > maxPx || h > maxPx) {
      if (w >= h) {
        h = (h * maxPx ~/ w);
        w = maxPx;
      } else {
        w = (w * maxPx ~/ h);
        h = maxPx;
      }
    }

    final canvas = web.HTMLCanvasElement()
      ..width = w
      ..height = h;
    final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D;
    ctx.drawImage(img, 0, 0, w, h);
    web.URL.revokeObjectURL(url);

    final blobDone = Completer<Uint8List>();
    canvas.toBlob(
      ((web.Blob? out) {
        if (out == null) {
          blobDone.completeError('toBlob failed');
          return;
        }
        final reader = web.FileReader();
        reader.addEventListener(
          'load',
          ((web.Event _) {
            blobDone.complete(
              (reader.result as JSArrayBuffer).toDart.asUint8List(),
            );
          }).toJS,
        );
        reader.readAsArrayBuffer(out);
      }).toJS,
      'image/jpeg',
      0.8.toJS,
    );

    return blobDone.future;
  }

  Future<String> _uploadImage(String itemId) async {
    final ref = FirebaseStorage.instance.ref('menu_images/$itemId.jpg');
    final task = ref.putData(
      _pickedImageBytes!,
      SettableMetadata(contentType: 'image/jpeg'),
    );

    task.snapshotEvents.listen(
      (snapshot) {
        if (mounted && snapshot.totalBytes > 0) {
          setState(() {
            _uploadProgress =
                snapshot.bytesTransferred / snapshot.totalBytes;
          });
        }
      },
      onError: (e) => debugPrint('Upload stream error: $e'),
    );

    await task;
    final url = await ref.getDownloadURL();
    debugPrint('Upload success. URL: $url');
    return url;
  }

  // ---------------------------------------------------------------------------
  // Save
  // ---------------------------------------------------------------------------

  Future<void> _onSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final provider = context.read<MenuProvider>();
    final itemId =
        _isEditMode ? widget.existingItem!.itemId : const Uuid().v4();

    String imageUrl = _imageUrl;
    if (_pickedImageBytes != null) {
      try {
        imageUrl = await _uploadImage(itemId);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Image upload failed: $e')),
        );
        setState(() => _isSaving = false);
        return;
      }
    }

    final item = MenuItem(
      itemId: itemId,
      itemName: _nameController.text.trim(),
      price: double.parse(_priceController.text.trim()),
      category: _selectedCategory,
      imageUrl: imageUrl,
      isAvailable: _isAvailable,
    );

    if (_isEditMode) {
      await provider.updateMenuItem(item);
    } else {
      await provider.addMenuItem(item);
    }

    if (!mounted) return;
    setState(() => _isSaving = false);
    Navigator.of(context).pop();
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: SizedBox(
        width: 420,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Title ──
                Text(
                  _isEditMode ? 'Edit Menu Item' : 'Add Menu Item',
                  style: GoogleFonts.inter(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 20),

                // ── Image upload ──
                Text(
                  'Image',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: _isSaving ? null : _pickImage,
                  child: Container(
                    height: 120,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: _pickedImageBytes != null
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.memory(
                                _pickedImageBytes!,
                                fit: BoxFit.cover,
                              ),
                              _changeOverlay(),
                            ],
                          )
                        : _imageUrl.isNotEmpty
                            ? Stack(
                                fit: StackFit.expand,
                                children: [
                                  WebNetworkImage(
                                    key: ValueKey(_imageUrl),
                                    url: _imageUrl,
                                    fit: BoxFit.cover,
                                    fallback: _uploadPlaceholder(),
                                  ),
                                  _changeOverlay(),
                                ],
                              )
                            : _uploadPlaceholder(),
                  ),
                ),
                const SizedBox(height: 18),

                // ── Item Name ──
                Text(
                  'Item Name',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _nameController,
                  style: GoogleFonts.inter(fontSize: 14),
                  decoration: const InputDecoration(
                    hintText: 'e.g. Nasi Kerabu',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Item name is required';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),

                // ── Price ──
                Text(
                  'Price (RM)',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _priceController,
                  style: GoogleFonts.inter(fontSize: 14),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d+\.?\d{0,2}'),
                    ),
                  ],
                  decoration: const InputDecoration(
                    hintText: '0.00',
                    prefixText: 'RM ',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Price is required';
                    }
                    final parsed = double.tryParse(value.trim());
                    if (parsed == null || parsed <= 0) {
                      return 'Enter a valid price';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),

                // ── Category ──
                Text(
                  'Category',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.navy,
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCategory,
                  decoration: const InputDecoration(),
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: AppColors.navy,
                  ),
                  items: MenuItem.allCategories
                      .map(
                        (cat) => DropdownMenuItem(
                          value: cat,
                          child: Text(cat),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedCategory = value);
                    }
                  },
                ),
                const SizedBox(height: 18),

                // ── Availability toggle ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Available',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.navy,
                      ),
                    ),
                    Switch(
                      value: _isAvailable,
                      activeThumbColor: AppColors.success,
                      onChanged: (val) => setState(() => _isAvailable = val),
                    ),
                  ],
                ),
                const SizedBox(height: 28),

                // ── Action buttons ──
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _isSaving
                            ? null
                            : () => Navigator.of(context).pop(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.navy,
                          side: const BorderSide(
                            color: AppColors.navy,
                            width: 1.5,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppSizes.buttonBorderRadius,
                            ),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _onSave,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.navy,
                          foregroundColor: AppColors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppSizes.buttonBorderRadius,
                            ),
                          ),
                        ),
                        child: _isSaving
                            ? _pickedImageBytes != null &&
                                    _uploadProgress != null
                                ? Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        'Uploading ${(_uploadProgress! * 100).toInt()}%',
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          color: AppColors.white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      LinearProgressIndicator(
                                        value: _uploadProgress,
                                        backgroundColor:
                                            Colors.white30,
                                        color: AppColors.gold,
                                      ),
                                    ],
                                  )
                                : const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.white,
                                    ),
                                  )
                            : Text(
                                _isEditMode ? 'Save' : 'Add',
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _uploadPlaceholder() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_photo_alternate_outlined,
            size: 32, color: Colors.grey.shade400),
        const SizedBox(height: 6),
        Text(
          'Tap to upload image',
          style: GoogleFonts.inter(
            fontSize: 12,
            color: Colors.grey.shade500,
          ),
        ),
      ],
    );
  }

  Widget _changeOverlay() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        color: Colors.black45,
        child: Text(
          'Tap to change',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 11,
            color: Colors.white,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
