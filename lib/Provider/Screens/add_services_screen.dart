// file: add_services_screen.dart
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

import 'Model/service_model.dart'; // your local Service model

class AddServicesScreen extends StatefulWidget {
  const AddServicesScreen({Key? key}) : super(key: key);

  @override
  State<AddServicesScreen> createState() => _AddServicesScreenState();
}

class _AddServicesScreenState extends State<AddServicesScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _accountController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();

  // Focus nodes (kept for styling)
  final FocusNode _titleFocus = FocusNode();
  final FocusNode _priceFocus = FocusNode();
  final FocusNode _locationFocus = FocusNode();
  final FocusNode _descriptionFocus = FocusNode();
  final FocusNode _accountFocus = FocusNode();
  final FocusNode _categoryFocus = FocusNode();
  final FocusNode _priceTypeFocus = FocusNode();

  // Selected values
  String? _selectedCategory;
  String? _selectedPriceType;
  String? _selectedFeature;
  String? _pickedImagePath;
  Uint8List? _pickedImageBytes;

  bool _isLoading = false;

  // UI constants
  final Color tealColor = const Color(0xFF008080);
  final Color focusColor = Colors.green;
  final Color defaultBorderColor = Colors.grey;

  final List<String> categories = [
    'Car Rental',
    'Visa Services',
    'Tour Packages',
    'Real Estate',
    'House Rental',
    'Flight Booking'
  ];

  final List<String> priceTypes = [
    'Per Day',
    'Per Event',
    'Per Service',
    'Per Ticket'
  ];

  final List<Map<String, dynamic>> featureOptions = [
    {"label": "Boost Ad For 7 Days", "value": "7", "price": 500},
    {"label": "Boost Ad For 15 Days", "value": "15", "price": 1000},
    {"label": "Boost Ad For 30 Days", "value": "30", "price": 2500},
  ];

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _priceController.addListener(_updateSummary);
    // keep focus listeners to trigger UI updates
    _titleFocus.addListener(() => setState(() {}));
    _priceFocus.addListener(() => setState(() {}));
    _locationFocus.addListener(() => setState(() {}));
    _descriptionFocus.addListener(() => setState(() {}));
    _accountFocus.addListener(() => setState(() {}));
    _categoryFocus.addListener(() => setState(() {}));
    _priceTypeFocus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _priceController.removeListener(_updateSummary);
    _titleController.dispose();
    _priceController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    _accountController.dispose();
    _dateController.dispose();

    _titleFocus.dispose();
    _priceFocus.dispose();
    _locationFocus.dispose();
    _descriptionFocus.dispose();
    _accountFocus.dispose();
    _categoryFocus.dispose();
    _priceTypeFocus.dispose();

    super.dispose();
  }

  // ---------------- IMAGE PICK ----------------
  Future<void> _pickImage() async {
    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1600,
        maxHeight: 1600,
      );

      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes();
        if (!mounted) return;
        setState(() {
          _pickedImageBytes = bytes;
          _pickedImagePath = pickedFile.path;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Image selected successfully!')),
        );
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No image selected')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Image pick error: $e')));
    }
  }

  // ---------------- DATE PICKER ----------------
  Future<void> _selectDate(BuildContext context) async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: DateTime(2030),
      builder: (context, child) => Theme(
        data: ThemeData.light().copyWith(
          primaryColor: tealColor,
          colorScheme: ColorScheme.light(primary: tealColor),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _dateController.text = "${picked.day}/${picked.month}/${picked.year}");
    }
  }

  // --- Price calculations (kept)
  double get _baseServicePrice {
    final priceText = _priceController.text;
    if (priceText.isEmpty) return 0.0;
    final cleanedPrice = priceText.replaceAll(RegExp(r'[^\d.]'), '');
    return double.tryParse(cleanedPrice) ?? 0.0;
  }

  double get _boostPrice {
    if (_selectedFeature == null) return 0.0;
    try {
      final opt = featureOptions.firstWhere((o) => o['value'] == _selectedFeature);
      return (opt['price'] as int).toDouble();
    } catch (e) {
      return 0.0;
    }
  }

  double get _totalSummaryPrice => _baseServicePrice + _boostPrice;
  void _updateSummary() => setState(() {});

  // ---------------- API SUBMIT ----------------
  // Changes here: uses emulator host 10.0.2.2 for Android. If you want to use actual device, replace host accordingly.
  String _apiBase() {
    // By default use Android emulator host. If you need to change, modify here.
    return "http://10.0.2.2:7246"; // <<-- change to http://192.168.x.x:7246 if testing on real device
  }

  Future<void> _submitServiceToApi() async {
    // Basic validation
    if (!_formKey.currentState!.validate() ||
        _selectedCategory == null ||
        _selectedPriceType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final uri = Uri.parse("${_apiBase()}/api/Service/CreateServices");

      var request = http.MultipartRequest('POST', uri);

      // NOTE: Match these field names to your backend exactly (case-sensitive)
      request.fields['Title'] = _titleController.text.trim();
      request.fields['Description'] = _descriptionController.text.trim();
      request.fields['Price'] = _priceController.text.trim();
      request.fields['PriceType'] = _selectedPriceType!;
      request.fields['Location'] = _locationController.text.trim();
      request.fields['Account'] = _accountController.text.trim();
      request.fields['Date'] = _dateController.text.trim();
      request.fields['Category'] = _selectedCategory!; // or CategoryId if API expects id

      // Optional: if your API needs provider ID (server-side), set it here:
      // request.fields['ProviderId'] = '123'; // replace with real provider id

      // If you selected boost feature, send it/final price
      if (_selectedFeature != null) {
        request.fields['BoostDays'] = _selectedFeature!;
        request.fields['BoostCharge'] = _boostPrice.toStringAsFixed(0);
      }

      // Attach image if picked (name must match backend IFormFile parameter)
      if (_pickedImagePath != null && _pickedImagePath!.isNotEmpty) {
        final file = await http.MultipartFile.fromPath(
          'ImageUrl', // <<-- change this to match your IFormFile parameter name on server
          _pickedImagePath!,
        );
        request.files.add(file);
      }

      // If your API requires auth token:
      // request.headers['Authorization'] = 'Bearer $token';

      // Send
      final streamedResponse = await request.send();
      final respStr = await streamedResponse.stream.bytesToString();

      if (streamedResponse.statusCode == 200 || streamedResponse.statusCode == 201) {
        // Assume backend returns created service JSON
        final Map<String, dynamic> jsonData = json.decode(respStr);

        // Convert to your Service model (adjust mapping based on returned JSON)
        final createdService = Service.fromJson(jsonData);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Service added successfully!')),
        );

        // Return the created service to previous screen
        Navigator.pop(context, createdService);
      } else {
        // Show backend error message
        String message = "Failed (${streamedResponse.statusCode})";
        try {
          final parsed = json.decode(respStr);
          message = parsed['message'] ?? parsed['error'] ?? respStr;
        } catch (_) {
          message = respStr;
        }
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $message')));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Network error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ---------------- UI helpers (kept from your original) ----------------
  InputDecoration _customInputDecoration({
    required String hintText,
    required bool hasFocus,
    Widget? suffixIcon,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14.0),
      borderSide: BorderSide(
        color: hasFocus ? focusColor : defaultBorderColor,
        width: hasFocus ? 1.8 : 1.0,
      ),
    );

    return InputDecoration(
      hintText: hintText,
      fillColor: Colors.white,
      filled: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: BorderSide(color: focusColor, width: 2.0),
      ),
      suffixIcon: suffixIcon,
    );
  }

  Widget _buildInputContainer({required bool hasFocus, required Widget child}) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: hasFocus ? focusColor.withOpacity(0.15) : Colors.grey.withOpacity(0.08),
            blurRadius: hasFocus ? 12 : 6,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required FocusNode focusNode,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    bool required = true,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      focusNode: focusNode,
      onTap: () => setState(() {}),
      onEditingComplete: () => setState(() => focusNode.unfocus()),
      validator: (value) {
        if (required && (value == null || value.trim().isEmpty)) {
          return 'This field is required';
        }
        return null;
      },
      decoration: _customInputDecoration(hintText: hintText, hasFocus: focusNode.hasFocus),
    );
  }

  Widget _buildDropdownField<T>({
    required T? value,
    required String hint,
    required List<T> items,
    required ValueChanged<T?> onChanged,
    required FocusNode focusNode,
    String? Function(T?)? validator,
  }) {
    return DropdownButtonFormField<T>(
      value: value,
      hint: Text(hint),
      isExpanded: true,
      focusNode: focusNode,
      validator: validator,
      decoration: _customInputDecoration(
        hintText: '',
        hasFocus: focusNode.hasFocus,
      ).copyWith(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14.0), borderSide: BorderSide(color: focusNode.hasFocus ? focusColor : defaultBorderColor)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14.0), borderSide: BorderSide(color: defaultBorderColor)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14.0), borderSide: BorderSide(color: focusColor, width: 2.0)),
      ),
      items: items.map<DropdownMenuItem<T>>((T item) {
        return DropdownMenuItem<T>(value: item, child: Text(item.toString()));
      }).toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildAddPictureSection() {
    final bool isImagePicked = _pickedImageBytes != null && _pickedImageBytes!.isNotEmpty;

    return GestureDetector(
      onTap: _pickImage,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isImagePicked ? focusColor.withOpacity(0.7) : Colors.grey.shade300,
            width: 1.3,
          ),
          boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 8, offset: const Offset(0, 4))],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Icon(isImagePicked ? Icons.check_circle : Icons.add_a_photo_outlined, color: isImagePicked ? focusColor : Colors.grey, size: 22),
                const SizedBox(width: 10),
                Expanded(child: Text(isImagePicked ? "Image Attached" : "Tap to Upload Image from Gallery", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: isImagePicked ? Colors.black : Colors.grey[700]))),
                Container(
                  width: 56,
                  height: 40,
                  decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(10), border: Border.all(color: Colors.grey.shade300)),
                  child: isImagePicked
                      ? Padding(
                    padding: const EdgeInsets.all(4.0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(_pickedImageBytes!, fit: BoxFit.cover),
                    ),
                  )
                      : const Icon(Icons.photo, color: Colors.grey),
                ),
              ],
            ),
            if (isImagePicked) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(_pickedImageBytes!, height: 160, width: double.infinity, fit: BoxFit.cover),
              ),
              TextButton.icon(
                onPressed: () => setState(() {
                  _pickedImageBytes = null;
                  _pickedImagePath = null;
                }),
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                label: const Text("Remove Image", style: TextStyle(color: Colors.red)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDateField() {
    return _buildInputContainer(
      hasFocus: false,
      child: TextFormField(
        controller: _dateController,
        readOnly: true,
        onTap: () => _selectDate(context),
        decoration: _customInputDecoration(
          hintText: "dd/mm/yyyy",
          hasFocus: false,
          suffixIcon: IconButton(icon: const Icon(Icons.calendar_today, color: Colors.grey), onPressed: () => _selectDate(context)),
        ),
      ),
    );
  }

  Widget _buildSummaryBox() {
    final basePrice = _baseServicePrice;
    final boostPrice = _boostPrice;
    final total = _totalSummaryPrice;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tealColor.withOpacity(0.25), width: 1.2),
        boxShadow: [BoxShadow(color: tealColor.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text("Order Summary", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const Divider(height: 20),
        _buildSummaryRow("Service Price:", "PKR ${basePrice.toStringAsFixed(0)}", color: Colors.black87),
        _buildSummaryRow("Boost Charge:", "PKR ${boostPrice.toStringAsFixed(0)}", color: Colors.red),
        const Divider(height: 20),
        _buildSummaryRow("Total Payable:", "PKR ${total.toStringAsFixed(0)}", color: tealColor),
      ]),
    );
  }

  Widget _buildSummaryRow(String label, String value, {Color color = Colors.black}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)), Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: color))]),
    );
  }

  // ---------------- MAIN BUILD ----------------
  @override
  Widget build(BuildContext context) {
    const double horizontalPadding = 16.0;

    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        title: const Text("Add Services", style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text("Enter Services Details", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),

            // Category Dropdown
            _buildLabel("Select Services Category"),
            _buildInputContainer(
              hasFocus: _categoryFocus.hasFocus || _selectedCategory != null,
              child: _buildDropdownField<String>(
                value: _selectedCategory,
                hint: "Select Category",
                items: categories,
                focusNode: _categoryFocus,
                onChanged: (newValue) => setState(() {
                  _selectedCategory = newValue;
                  _categoryFocus.unfocus();
                }),
                validator: (value) => value == null ? 'Please select a category' : null,
              ),
            ),
            const SizedBox(height: 15),

            // Title
            _buildLabel("Service Title"),
            _buildInputContainer(hasFocus: _titleFocus.hasFocus, child: _buildTextField(controller: _titleController, hintText: "Enter Service Title", focusNode: _titleFocus)),
            const SizedBox(height: 15),

            // Price + Price Type
            _buildLabel("Price"),
            Row(children: [
              Expanded(
                flex: 2,
                child: _buildInputContainer(
                  hasFocus: _priceFocus.hasFocus,
                  child: _buildTextField(
                    controller: _priceController,
                    hintText: "PKR 15000",
                    focusNode: _priceFocus,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: _buildInputContainer(
                  hasFocus: _priceTypeFocus.hasFocus || _selectedPriceType != null,
                  child: _buildDropdownField<String>(
                    value: _selectedPriceType,
                    hint: "Per Event",
                    items: priceTypes,
                    focusNode: _priceTypeFocus,
                    onChanged: (newValue) => setState(() {
                      _selectedPriceType = newValue;
                      _priceTypeFocus.unfocus();
                    }),
                    validator: (value) => value == null ? 'Select price type' : null,
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 15),

            // Location
            _buildLabel("Location"),
            _buildInputContainer(hasFocus: _locationFocus.hasFocus, child: _buildTextField(controller: _locationController, hintText: "Enter Location", focusNode: _locationFocus)),
            const SizedBox(height: 15),

            // Description
            _buildLabel("Description"),
            _buildInputContainer(hasFocus: _descriptionFocus.hasFocus, child: _buildTextField(controller: _descriptionController, hintText: "Enter Description", maxLines: 3, focusNode: _descriptionFocus, required: false)),
            const SizedBox(height: 20),

            // Image Upload
            _buildAddPictureSection(),
            const SizedBox(height: 20),

            // Date Field
            _buildLabel("Select Date"),
            _buildDateField(),
            const SizedBox(height: 20),

            // Account Info
            _buildLabel("Account Info"),
            _buildInputContainer(hasFocus: _accountFocus.hasFocus, child: _buildTextField(controller: _accountController, hintText: "Enter Account Details (Optional)", focusNode: _accountFocus, required: false)),
            const SizedBox(height: 20),

            // Feature This Ad (Boost)
            _buildLabel("Feature This Ad (Optional)"),
            _buildInputContainer(hasFocus: false, child: Column(children: featureOptions.map((option) {
              return CheckboxListTile(
                title: Text("${option['label']} (PKR ${option['price']})"),
                value: _selectedFeature == option['value'],
                onChanged: (bool? value) => setState(() {
                  _selectedFeature = value! ? option['value'] : null;
                  _updateSummary();
                }),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                activeColor: tealColor,
              );
            }).toList())),
            const SizedBox(height: 20),

            // Summary Box
            _buildSummaryBox(),
            const SizedBox(height: 20),

            // Submit Button (calls API)
            SizedBox(
              width: double.infinity,
              child: _isLoading
                  ? Center(child: CircularProgressIndicator(color: tealColor))
                  : ElevatedButton.icon(
                onPressed: _submitServiceToApi,
                icon: const Icon(Icons.send, size: 20),
                label: const Text("Submit Service", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                style: ElevatedButton.styleFrom(backgroundColor: tealColor, foregroundColor: Colors.white, elevation: 5, padding: const EdgeInsets.symmetric(vertical: 14), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              ),
            ),
            const SizedBox(height: 36),
          ]),
        ),
      ),
    );
  }
}



// // file: add_services_screen.dart
//
// import 'dart:typed_data'; // Required for Uint8List and Image.memory
// import 'package:flutter/material.dart';
// import 'package:image_picker/image_picker.dart';
// // import 'package:flutter/foundation.dart' show kIsWeb; // kIsWeb is not strictly necessary if dart:io is already removed
//
// // فرض کریں کہ 'service_model.dart' اسی فولڈر میں موجود ہے
// import 'Model/service_model.dart'; // Ensure this path is correct
//
// // === ServiceModel Placeholder (REMOVED: Using Service model directly now) ===
//
// class AddServicesScreen extends StatefulWidget {
//   const AddServicesScreen({Key? key}) : super(key: key);
//
//   @override
//   State<AddServicesScreen> createState() => _AddServicesScreenState();
// }
//
// class _AddServicesScreenState extends State<AddServicesScreen> {
//   final _formKey = GlobalKey<FormState>();
//
//   // Text Editing Controllers
//   final TextEditingController _titleController = TextEditingController();
//   final TextEditingController _priceController = TextEditingController();
//   final TextEditingController _locationController = TextEditingController();
//   final TextEditingController _descriptionController = TextEditingController();
//   final TextEditingController _accountController = TextEditingController();
//   final TextEditingController _dateController = TextEditingController();
//
//   // Focus Nodes for custom styling
//   final FocusNode _titleFocus = FocusNode();
//   final FocusNode _priceFocus = FocusNode();
//   final FocusNode _locationFocus = FocusNode();
//   final FocusNode _descriptionFocus = FocusNode();
//   final FocusNode _accountFocus = FocusNode();
//   final FocusNode _categoryFocus = FocusNode();
//   final FocusNode _priceTypeFocus = FocusNode();
//
//   // Selected values
//   String? _selectedCategory;
//   String? _selectedPriceType;
//   String? _selectedFeature;
//   String? _pickedImagePath;
//   Uint8List? _pickedImageBytes; // Stores image data locally
//
//   // Loading state (kept for visual feedback)
//   bool _isLoading = false;
//
//   // Constants
//   final Color tealColor = const Color(0xFF008080);
//   final Color focusColor = Colors.green.shade600;
//   final Color defaultBorderColor = Colors.grey.shade300;
//
//   final List<String> categories = [
//     'Car Rental', 'Visa Services', 'Tour Packages', 'Real Estate',
//     'House Rental', 'Flight Booking'
//   ];
//   final List<String> priceTypes = [
//     'Per Day', 'Per Event', 'Per Service', 'Per Ticket'
//   ];
//   final List<Map<String, dynamic>> featureOptions = [
//     {"label": "Boost Ad For 7 Days", "value": "7", "price": 500},
//     {"label": "Boost Ad For 15 Days", "value": "15", "price": 1000},
//     {"label": "Boost Ad For 30 Days", "value": "30", "price": 2500},
//   ];
//
//   final ImagePicker _picker = ImagePicker();
//
//   @override
//   void initState() {
//     super.initState();
//     _priceController.addListener(_updateSummary);
//     _titleFocus.addListener(() => setState(() {}));
//     _priceFocus.addListener(() => setState(() {}));
//     _locationFocus.addListener(() => setState(() {}));
//     _descriptionFocus.addListener(() => setState(() {}));
//     _accountFocus.addListener(() => setState(() {}));
//     _categoryFocus.addListener(() => setState(() {}));
//     _priceTypeFocus.addListener(() => setState(() {}));
//   }
//
//   @override
//   void dispose() {
//     _priceController.removeListener(_updateSummary);
//     _titleController.dispose();
//     _priceController.dispose();
//     _locationController.dispose();
//     _descriptionController.dispose();
//     _accountController.dispose();
//     _dateController.dispose();
//
//     _titleFocus.dispose();
//     _priceFocus.dispose();
//     _locationFocus.dispose();
//     _descriptionFocus.dispose();
//     _accountFocus.dispose();
//     _categoryFocus.dispose();
//     _priceTypeFocus.dispose();
//
//     super.dispose();
//   }
//
//   // ===================== IMAGE PICK =====================
//   Future<void> _pickImage() async {
//     try {
//       final XFile? pickedFile = await _picker.pickImage(
//         source: ImageSource.gallery,
//         imageQuality: 80,
//         maxWidth: 1600,
//         maxHeight: 1600,
//       );
//
//       if (pickedFile != null) {
//         final bytes = await pickedFile.readAsBytes();
//
//         if (!mounted) return;
//         setState(() {
//           _pickedImageBytes = bytes;
//           _pickedImagePath = pickedFile.path;
//         });
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text('Image selected successfully!')),
//         );
//       } else {
//         if (!mounted) return;
//         ScaffoldMessenger.of(context).showSnackBar(
//           const SnackBar(content: Text('No image selected.')),
//         );
//       }
//     } catch (e) {
//       if (!mounted) return;
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Error picking image: $e')),
//       );
//     }
//   }
//
//   // ===================== LOCAL SAVE AND RETURN FUNCTION =====================
//   void _submitServiceLocally() {
//     if (!_formKey.currentState!.validate() || _selectedCategory == null || _selectedPriceType == null) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         const SnackBar(content: Text('Please fill all required fields.')),
//       );
//       return;
//     }
//
//     setState(() => _isLoading = true);
//
//     try {
//       final priceString = _priceController.text.replaceAll(RegExp(r'[^\d.]'), '');
//
//       // 1. Create the Service object
//       final newService = Service(
//         category: _selectedCategory!,
//         title: _titleController.text.trim(),
//         // Note: price is stored as string in Service model, but parsed as double for calculations here
//         price: priceString,
//         priceType: _selectedPriceType!,
//         location: _locationController.text.trim(),
//         description: _descriptionController.text.trim(),
//         // Note: For imagePath, we'll use a placeholder or null since the actual file path won't work across sessions
//         imagePath: _pickedImagePath,
//         account: _accountController.text.trim(),
//         date: _dateController.text.trim(),
//       );
//
//       // 2. Return the new Service object to the previous screen (ProviderDashboardScreen)
//       Navigator.pop(context, newService);
//
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text("Error submitting service: $e")),
//       );
//     } finally {
//       // Note: We don't need to reset the form here since we are popping the screen.
//       setState(() => _isLoading = false);
//     }
//   }
//
//   // ===================== DATE PICKER =====================
//   Future<void> _selectDate(BuildContext context) async {
//     final DateTime now = DateTime.now();
//     final DateTime? picked = await showDatePicker(
//       context: context,
//       initialDate: now,
//       firstDate: now,
//       lastDate: DateTime(2030),
//       builder: (context, child) {
//         return Theme(
//           data: ThemeData.light().copyWith(
//             primaryColor: tealColor,
//             colorScheme: ColorScheme.light(primary: tealColor),
//             buttonTheme: const ButtonThemeData(textTheme: ButtonTextTheme.primary),
//           ),
//           child: child!,
//         );
//       },
//     );
//     if (picked != null) {
//       setState(() {
//         _dateController.text = "${picked.day}/${picked.month}/${picked.year}";
//       });
//     }
//   }
//
//   // --- Calculations ---
//   double get _baseServicePrice {
//     final priceText = _priceController.text;
//     if (priceText.isEmpty) return 0.0;
//     final cleanedPrice = priceText.replaceAll(RegExp(r'[^\d.]'), '');
//     return double.tryParse(cleanedPrice) ?? 0.0;
//   }
//
//   double get _boostPrice {
//     if (_selectedFeature == null) return 0.0;
//     try {
//       final selectedOption = featureOptions.firstWhere(
//             (option) => option['value'] == _selectedFeature,
//       );
//       return (selectedOption['price'] as int).toDouble();
//     } catch (e) {
//       return 0.0;
//     }
//   }
//
//   double get _totalSummaryPrice => _baseServicePrice + _boostPrice;
//
//   void _updateSummary() => setState(() {});
//
//   // --- Styling Helpers ---
//   InputDecoration _customInputDecoration({
//     required String hintText,
//     required bool hasFocus,
//     Widget? suffixIcon,
//   }) {
//     final border = OutlineInputBorder(
//       borderRadius: BorderRadius.circular(14.0),
//       borderSide: BorderSide(
//         color: hasFocus ? focusColor : defaultBorderColor,
//         width: hasFocus ? 1.8 : 1.0,
//       ),
//     );
//
//     return InputDecoration(
//       hintText: hintText,
//       fillColor: Colors.white,
//       filled: true,
//       contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
//       border: border,
//       enabledBorder: border,
//       focusedBorder: border.copyWith(
//         borderSide: BorderSide(color: focusColor, width: 2.0),
//       ),
//       suffixIcon: suffixIcon,
//     );
//   }
//
//   Widget _buildInputContainer({required bool hasFocus, required Widget child}) {
//     return AnimatedContainer(
//       duration: const Duration(milliseconds: 250),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(16),
//         boxShadow: [
//           BoxShadow(
//             color: hasFocus ? focusColor.withOpacity(0.15) : Colors.grey.withOpacity(0.08),
//             blurRadius: hasFocus ? 12 : 6,
//             offset: const Offset(0, 4),
//           ),
//         ],
//       ),
//       child: child,
//     );
//   }
//
//   Widget _buildLabel(String text) {
//     return Padding(
//       padding: const EdgeInsets.only(bottom: 8.0),
//       child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
//     );
//   }
//
//   Widget _buildTextField({
//     required TextEditingController controller,
//     required String hintText,
//     required FocusNode focusNode,
//     int maxLines = 1,
//     TextInputType keyboardType = TextInputType.text,
//     bool required = true,
//   }) {
//     return TextFormField(
//       controller: controller,
//       maxLines: maxLines,
//       keyboardType: keyboardType,
//       focusNode: focusNode,
//       onTap: () => setState(() {}),
//       onEditingComplete: () => setState(() => focusNode.unfocus()),
//       validator: (value) {
//         if (required && (value == null || value.trim().isEmpty)) {
//           return 'This field is required';
//         }
//         return null;
//       },
//       decoration: _customInputDecoration(
//         hintText: hintText,
//         hasFocus: focusNode.hasFocus,
//       ),
//     );
//   }
//
//   Widget _buildDropdownField<T>({
//     required T? value,
//     required String hint,
//     required List<T> items,
//     required ValueChanged<T?> onChanged,
//     required FocusNode focusNode,
//     String? Function(T?)? validator,
//   }) {
//     return DropdownButtonFormField<T>(
//       value: value,
//       hint: Text(hint),
//       isExpanded: true,
//       focusNode: focusNode,
//       validator: validator,
//       decoration: _customInputDecoration(
//         hintText: '',
//         hasFocus: focusNode.hasFocus,
//       ).copyWith(
//         contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
//         border: OutlineInputBorder(borderRadius: BorderRadius.circular(14.0), borderSide: BorderSide(color: focusNode.hasFocus ? focusColor : defaultBorderColor)),
//         enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14.0), borderSide: BorderSide(color: defaultBorderColor)),
//         focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14.0), borderSide: BorderSide(color: focusColor, width: 2.0)),
//       ),
//       items: items.map<DropdownMenuItem<T>>((T item) {
//         return DropdownMenuItem<T>(value: item, child: Text(item.toString()));
//       }).toList(),
//       onChanged: onChanged,
//     );
//   }
//
//   // ===================== IMAGE SECTION BUILDER =====================
//   Widget _buildAddPictureSection() {
//     final bool isImagePicked = _pickedImageBytes != null && _pickedImageBytes!.isNotEmpty;
//
//     return GestureDetector(
//       onTap: _pickImage,
//       child: Container(
//         width: double.infinity,
//         padding: const EdgeInsets.all(12),
//         decoration: BoxDecoration(
//           color: Colors.white,
//           borderRadius: BorderRadius.circular(16),
//           border: Border.all(
//             color: isImagePicked ? focusColor.withOpacity(0.7) : Colors.grey.shade300,
//             width: 1.3,
//           ),
//           boxShadow: [
//             BoxShadow(
//               color: Colors.grey.withOpacity(0.1),
//               blurRadius: 8,
//               offset: const Offset(0, 4),
//             ),
//           ],
//         ),
//         child: Column(
//           children: [
//             Row(
//               children: [
//                 Icon(isImagePicked ? Icons.check_circle : Icons.add_a_photo_outlined,
//                     color: isImagePicked ? focusColor : Colors.grey, size: 22),
//                 const SizedBox(width: 10),
//                 Expanded(
//                   child: Text(
//                     isImagePicked ? "Image Attached" : "Tap to Upload Image from Gallery",
//                     style: TextStyle(
//                       fontSize: 16,
//                       fontWeight: FontWeight.w600,
//                       color: isImagePicked ? Colors.black : Colors.grey[700],
//                     ),
//                   ),
//                 ),
//                 Container(
//                   width: 56,
//                   height: 40,
//                   decoration: BoxDecoration(
//                     color: Colors.grey.shade100,
//                     borderRadius: BorderRadius.circular(10),
//                     border: Border.all(color: Colors.grey.shade300),
//                   ),
//                   child: isImagePicked
//                       ? Padding(
//                     padding: const EdgeInsets.all(4.0),
//                     child: ClipRRect(
//                       borderRadius: BorderRadius.circular(8),
//                       // Use Image.memory
//                       child: Image.memory(
//                         _pickedImageBytes!,
//                         fit: BoxFit.cover,
//                       ),
//                     ),
//                   )
//                       : const Icon(Icons.photo, color: Colors.grey),
//                 ),
//               ],
//             ),
//             // Full Preview Section
//             if (isImagePicked) ...[
//               const SizedBox(height: 12),
//               ClipRRect(
//                 borderRadius: BorderRadius.circular(12),
//                 child: Image.memory( // Use Image.memory
//                   _pickedImageBytes!,
//                   height: 160,
//                   width: double.infinity,
//                   fit: BoxFit.cover,
//                 ),
//               ),
//               TextButton.icon(
//                 onPressed: () {
//                   setState(() {
//                     _pickedImageBytes = null;
//                     _pickedImagePath = null;
//                   });
//                 },
//                 icon: const Icon(Icons.delete_outline, color: Colors.red),
//                 label: const Text("Remove Image", style: TextStyle(color: Colors.red)),
//               ),
//             ],
//           ],
//         ),
//       ),
//     );
//   }
//
//   Widget _buildDateField() {
//     return _buildInputContainer(
//       hasFocus: false,
//       child: TextFormField(
//         controller: _dateController,
//         readOnly: true,
//         onTap: () => _selectDate(context),
//         decoration: _customInputDecoration(
//           hintText: "dd/mm/yyyy",
//           hasFocus: false,
//           suffixIcon: IconButton(
//             icon: const Icon(Icons.calendar_today, color: Colors.grey),
//             onPressed: () => _selectDate(context),
//           ),
//         ),
//       ),
//     );
//   }
//
//   Widget _buildSummaryBox() {
//     final basePrice = _baseServicePrice;
//     final boostPrice = _boostPrice;
//     final total = _totalSummaryPrice;
//
//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: tealColor.withOpacity(0.25), width: 1.2),
//         boxShadow: [
//           BoxShadow(color: tealColor.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, 4)),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           const Text("Order Summary", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
//           const Divider(height: 20),
//           _buildSummaryRow("Service Price:", "PKR ${basePrice.toStringAsFixed(0)}", color: Colors.black87),
//           _buildSummaryRow("Boost Charge:", "PKR ${boostPrice.toStringAsFixed(0)}", color: Colors.red.shade700),
//           const Divider(height: 20),
//           _buildSummaryRow("Total Payable:", "PKR ${total.toStringAsFixed(0)}", color: tealColor),
//         ],
//       ),
//     );
//   }
//
//   Widget _buildSummaryRow(String label, String value, {Color color = Colors.black}) {
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 4.0),
//       child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
//         Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
//         Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: color)),
//       ]),
//     );
//   }
//
//   // --- Main Build ---
//   @override
//   Widget build(BuildContext context) {
//     const double horizontalPadding = 16.0;
//
//     return Scaffold(
//       backgroundColor: Colors.grey.shade50,
//       appBar: AppBar(
//         title: const Text("Add Services", style: TextStyle(fontWeight: FontWeight.bold)),
//         centerTitle: true,
//         backgroundColor: Colors.white,
//         elevation: 1,
//         iconTheme: const IconThemeData(color: Colors.black),
//       ),
//       body: Form(
//         key: _formKey,
//         child: SingleChildScrollView(
//           padding: const EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 20),
//           child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
//             const Text("Enter Services Details", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
//             const SizedBox(height: 20),
//
//             // Category Dropdown
//             _buildLabel("Select Services Category"),
//             _buildInputContainer(
//               hasFocus: _categoryFocus.hasFocus || _selectedCategory != null,
//               child: _buildDropdownField<String>(
//                 value: _selectedCategory,
//                 hint: "Select Category",
//                 items: categories,
//                 focusNode: _categoryFocus,
//                 onChanged: (newValue) {
//                   setState(() {
//                     _selectedCategory = newValue;
//                     _categoryFocus.unfocus();
//                   });
//                 },
//                 validator: (value) => value == null ? 'Please select a category' : null,
//               ),
//             ),
//             const SizedBox(height: 15),
//
//             // Title
//             _buildLabel("Service Title"),
//             _buildInputContainer(hasFocus: _titleFocus.hasFocus, child: _buildTextField(controller: _titleController, hintText: "Enter Service Title", focusNode: _titleFocus)),
//             const SizedBox(height: 15),
//
//             // Price + Price Type
//             _buildLabel("Price"),
//             Row(children: [
//               Expanded(
//                 flex: 2,
//                 child: _buildInputContainer(
//                   hasFocus: _priceFocus.hasFocus,
//                   child: _buildTextField(
//                     controller: _priceController,
//                     hintText: "PKR 15000",
//                     focusNode: _priceFocus,
//                     keyboardType: const TextInputType.numberWithOptions(decimal: true),
//                   ),
//                 ),
//               ),
//               const SizedBox(width: 10),
//               Expanded(
//                 flex: 3,
//                 child: _buildInputContainer(
//                   hasFocus: _priceTypeFocus.hasFocus || _selectedPriceType != null,
//                   child: _buildDropdownField<String>(
//                     value: _selectedPriceType,
//                     hint: "Per Event",
//                     items: priceTypes,
//                     focusNode: _priceTypeFocus,
//                     onChanged: (newValue) {
//                       setState(() {
//                         _selectedPriceType = newValue;
//                         _priceTypeFocus.unfocus();
//                       });
//                     },
//                     validator: (value) => value == null ? 'Select price type' : null,
//                   ),
//                 ),
//               ),
//             ]),
//             const SizedBox(height: 15),
//
//             // Location
//             _buildLabel("Location"),
//             _buildInputContainer(hasFocus: _locationFocus.hasFocus, child: _buildTextField(controller: _locationController, hintText: "Enter Location", focusNode: _locationFocus)),
//             const SizedBox(height: 15),
//
//             // Description
//             _buildLabel("Description"),
//             _buildInputContainer(hasFocus: _descriptionFocus.hasFocus, child: _buildTextField(controller: _descriptionController, hintText: "Enter Description", maxLines: 3, focusNode: _descriptionFocus, required: false)),
//             const SizedBox(height: 20),
//
//             // Image Upload
//             _buildAddPictureSection(),
//             const SizedBox(height: 20),
//
//             // Date Field
//             _buildLabel("Select Date"),
//             _buildDateField(),
//             const SizedBox(height: 20),
//
//             // Account Info
//             _buildLabel("Account Info"),
//             _buildInputContainer(hasFocus: _accountFocus.hasFocus, child: _buildTextField(controller: _accountController, hintText: "Enter Account Details (Optional)", focusNode: _accountFocus, required: false)),
//             const SizedBox(height: 20),
//
//             // Feature This Ad (Boost)
//             _buildLabel("Feature This Ad (Optional)"),
//             _buildInputContainer(hasFocus: false, child: Column(
//               children: featureOptions.map((option) {
//                 return CheckboxListTile(
//                   title: Text("${option['label']} (PKR ${option['price']})"),
//                   value: _selectedFeature == option['value'],
//                   onChanged: (bool? value) {
//                     setState(() {
//                       _selectedFeature = value! ? option['value'] : null;
//                       _updateSummary();
//                     });
//                   },
//                   controlAffinity: ListTileControlAffinity.leading,
//                   contentPadding: const EdgeInsets.symmetric(horizontal: 10),
//                   activeColor: tealColor,
//                 );
//               }).toList(),
//             )),
//             const SizedBox(height: 20),
//
//             // Summary Box
//             _buildSummaryBox(),
//             const SizedBox(height: 20),
//
//             // Submit Button
//             SizedBox(
//               width: double.infinity,
//               child: _isLoading
//                   ? Center(child: CircularProgressIndicator(color: tealColor))
//                   : ElevatedButton.icon(
//                 onPressed: _submitServiceLocally, // 💥 FUNCTION CHANGED 💥
//                 icon: const Icon(Icons.send, size: 20),
//                 label: const Text("Submit Service", style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)), // 💥 LABEL CHANGED 💥
//                 style: ElevatedButton.styleFrom(
//                   backgroundColor: tealColor,
//                   foregroundColor: Colors.white,
//                   elevation: 5,
//                   padding: const EdgeInsets.symmetric(vertical: 14),
//                   shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//                 ),
//               ),
//             ),
//             const SizedBox(height: 36),
//           ]),
//         ),
//       ),
//     );
//   }
// }