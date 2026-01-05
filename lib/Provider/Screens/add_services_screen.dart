import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AddServicesScreen extends StatefulWidget {
  const AddServicesScreen({super.key});

  @override
  State<AddServicesScreen> createState() => _AddServicesScreenState();
}

class _AddServicesScreenState extends State<AddServicesScreen> {
  final _formKey = GlobalKey<FormState>();
  static const int serviceprice = 500;

  // Controllers
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _priceController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _accountController = TextEditingController();
  final TextEditingController _dateController = TextEditingController();

  // Focus nodes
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

  // Colors
  final Color tealColor = const Color(0xFF008080);
  final Color focusColor = const Color(0xFF008080);
  final Color defaultBorderColor = Colors.grey.shade300;

  final List<String> categories = ['Car Rental', 'Visa Services', 'Tour Packages', 'Real Estate', 'House Rental', 'Flight Booking'];
  final List<String> priceTypes = ['Per Day', 'Per Event', 'Per Service', 'Per Ticket'];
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
    // Refresh UI on focus changes for animations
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
    super.dispose();
  }

  void _updateSummary() => setState(() {});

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
    } catch (e) { return 0.0; }
  }

  double get _totalSummaryPrice => _baseServicePrice + _boostPrice;

  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _pickedImageBytes = bytes;
        _pickedImagePath = pickedFile.path;
      });
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() => _dateController.text = "${picked.day}/${picked.month}/${picked.year}");
    }
  }

  Future<void> _submitToFirebase() async {
    if (!_formKey.currentState!.validate() || _selectedCategory == null || _selectedPriceType == null || _pickedImagePath == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please complete all fields and select an image.')));
      return;
    }

    setState(() => _isLoading = true);
    try {
      String fileName = 'services/${DateTime.now().millisecondsSinceEpoch}.jpg';
      Reference storageRef = FirebaseStorage.instance.ref().child(fileName);
      UploadTask uploadTask = storageRef.putFile(File(_pickedImagePath!), SettableMetadata(contentType: 'image/jpeg'));
      TaskSnapshot snapshot = await uploadTask;
      String downloadUrl = await snapshot.ref.getDownloadURL();

      String providerId = FirebaseAuth.instance.currentUser!.uid;

      await FirebaseFirestore.instance.collection('Services').add({
        'providerId': providerId,
        'status': 'pending', // Pending approval
        'isApproved': false,
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'price': _priceController.text.trim(),
        'priceType': _selectedPriceType,
        'location': _locationController.text.trim(),
        'account': _accountController.text.trim(),
        'date': _dateController.text.trim(),
        'category': _selectedCategory,
        'imageUrl': downloadUrl,
        'boostDays': _selectedFeature ?? "0",
        'boostCharge': _boostPrice,
        'totalPrice': _totalSummaryPrice,
        'createdAt': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Service added Successfully!')));
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
       appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black), // Back Arrow
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("Add Services",style: TextStyle(fontWeight: FontWeight.bold, fontSize: 28, color: Colors.black)),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLabel("Select Services Category"),
              _buildHoverInput(
                focusNode: _categoryFocus,
                child: _buildDropdownField<String>(
                  value: _selectedCategory,
                  hint: "Select Category",
                  items: categories,
                  focusNode: _categoryFocus,
                  onChanged: (v) => setState(() => _selectedCategory = v),
                  validator: (v) => v == null ? 'Required' : null,
                ),
              ),
              const SizedBox(height: 15),

              _buildLabel("Service Title"),
              _buildHoverInput(
                focusNode: _titleFocus,
                child: _buildTextField(controller: _titleController, hintText: "Enter Service Title", focusNode: _titleFocus),
              ),
              const SizedBox(height: 15),

              _buildLabel("Price & Type"),
              Row(
                children: [
                  Expanded(flex: 2, child: _buildHoverInput(focusNode: _priceFocus, child: _buildTextField(controller: _priceController, hintText: "Amount", focusNode: _priceFocus, keyboardType: TextInputType.number))),
                  const SizedBox(width: 10),
                  Expanded(flex: 3, child: _buildHoverInput(focusNode: _priceTypeFocus, child: _buildDropdownField<String>(value: _selectedPriceType, hint: "Per Event", items: priceTypes, focusNode: _priceTypeFocus, onChanged: (v) => setState(() => _selectedPriceType = v)))),
                ],
              ),
              const SizedBox(height: 15),

              _buildLabel("Location"),
              _buildHoverInput(focusNode: _locationFocus, child: _buildTextField(controller: _locationController, hintText: "Enter Location", focusNode: _locationFocus)),
              const SizedBox(height: 15),

              _buildLabel("Description"),
              _buildHoverInput(focusNode: _descriptionFocus, child: _buildTextField(controller: _descriptionController, hintText: "Enter Description", maxLines: 3, focusNode: _descriptionFocus)),
              const SizedBox(height: 20),

              _buildAddPictureSection(),
              const SizedBox(height: 20),

              _buildLabel("Select Date"),
              _buildHoverInput(focusNode: FocusNode(), child: _buildDateField()), // Date picker hover
              const SizedBox(height: 20),

              _buildLabel("Feature This Ad (Optional)"),
              _buildHoverInput(focusNode: FocusNode(), child: Column(children: featureOptions.map((opt) => CheckboxListTile(title: Text("${opt['label']} (PKR ${opt['price']})"), value: _selectedFeature == opt['value'], onChanged: (val) => setState(() => _selectedFeature = val! ? opt['value'] : null), activeColor: tealColor)).toList())),
              const SizedBox(height: 20),

              _buildSummaryBox(),
              const SizedBox(height: 30),

              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton(
                onPressed: _submitToFirebase,
                style: ElevatedButton.styleFrom(backgroundColor: tealColor, minimumSize: const Size(double.infinity, 55), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: const Text("Upload Service", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  // --- HOVER WRAPPER FOR INPUTS ---
  Widget _buildHoverInput({required FocusNode focusNode, required Widget child}) {
    return _HoverContainer(focusNode: focusNode, child: child);
  }

  Widget _buildLabel(String text) => Padding(padding: const EdgeInsets.only(bottom: 8.0, left: 4), child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.black87)));

  Widget _buildTextField({required TextEditingController controller, required String hintText, required FocusNode focusNode, int maxLines = 1, TextInputType keyboardType = TextInputType.text}) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      focusNode: focusNode,
      decoration: InputDecoration(hintText: hintText, border: InputBorder.none, contentPadding: const EdgeInsets.all(16)),
      validator: (v) => (v == null || v.isEmpty) ? 'Required' : null,
    );
  }

  Widget _buildDropdownField<T>({required T? value, required String hint, required List<T> items, required ValueChanged<T?> onChanged, required FocusNode focusNode, String? Function(T?)? validator}) {
    return DropdownButtonFormField<T>(
      value: value,
      hint: Text(hint),
      isExpanded: true,
      focusNode: focusNode,
      decoration: const InputDecoration(border: InputBorder.none, contentPadding: EdgeInsets.symmetric(horizontal: 16)),
      items: items.map((T item) => DropdownMenuItem<T>(value: item, child: Text(item.toString()))).toList(),
      onChanged: onChanged,
      validator: validator,
    );
  }

  Widget _buildDateField() => TextFormField(
    controller: _dateController,
    readOnly: true,
    onTap: () => _selectDate(context),
    decoration: const InputDecoration(hintText: "dd/mm/yyyy", border: InputBorder.none, contentPadding: EdgeInsets.all(16), suffixIcon: Icon(Icons.calendar_today, size: 20)),
  );

  Widget _buildAddPictureSection() {
    bool hasImg = _pickedImageBytes != null;
    return GestureDetector(
      onTap: _pickImage,
      child: _HoverContainer(
        focusNode: FocusNode(),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(hasImg ? Icons.check_circle : Icons.camera_enhance_rounded, color: hasImg ? Colors.green : Colors.grey, size: 30),
              const SizedBox(height: 8),
              Text(hasImg ? "Image Selected" : "Tap to Upload Service Image", style: TextStyle(color: hasImg ? Colors.green : Colors.grey)),
              if (hasImg) ...[const SizedBox(height: 10), ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.memory(_pickedImageBytes!, height: 150, width: double.infinity, fit: BoxFit.cover))]
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryBox() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: tealColor.withOpacity(0.05), borderRadius: BorderRadius.circular(15), border: Border.all(color: tealColor.withOpacity(0.1))),
      child: Column(
        children: [
          _summaryRow("Service Fee", "PKR $serviceprice"),
          _summaryRow("Boost Charge", "PKR ${_boostPrice.toInt()}", isRed: true),
          const Divider(),
          _summaryRow("Grand Total", "PKR ${_totalSummaryPrice.toInt()}", isBold: true),
        ],
      ),
    );
  }

  Widget _summaryRow(String l, String v, {bool isRed = false, bool isBold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(l), Text(v, style: TextStyle(color: isRed ? Colors.red : (isBold ? tealColor : Colors.black), fontWeight: isBold ? FontWeight.bold : FontWeight.normal))]),
  );
}

// ---------------------------------------------------------
// CUSTOM HOVER CONTAINER FOR ALL INPUTS
// ---------------------------------------------------------
class _HoverContainer extends StatefulWidget {
  final Widget child;
  final FocusNode focusNode;
  const _HoverContainer({required this.child, required this.focusNode});

  @override
  State<_HoverContainer> createState() => _HoverContainerState();
}

class _HoverContainerState extends State<_HoverContainer> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    bool isActive = _isHovered || widget.focusNode.hasFocus;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isActive ? const Color(0xFF008080) : Colors.grey.shade300, width: isActive ? 1.5 : 1.0),
          boxShadow: [
            BoxShadow(
              color: isActive ? Colors.black.withOpacity(0.08) : Colors.black.withOpacity(0.03),
              blurRadius: isActive ? 12 : 4,
              offset: Offset(0, isActive ? 4 : 2),
            )
          ],
        ),
        // Hover/Focus par card thoda upar uthega
        transform: isActive ? (Matrix4.identity()..translate(0, -2, 0)) : Matrix4.identity(),
        child: widget.child,
      ),
    );
  }
}