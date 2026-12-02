import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../widgets/animated_button.dart';
import '../../models/service_model.dart';
import '../../constants/app_categories.dart';
import '../../services/category_service.dart';
import '../../services/firestore_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/image_utils.dart';
import '../../utils/validators.dart';
import '../../utils/app_strings.dart';

class AddServicesScreen extends StatefulWidget {
  final ServiceModel? existingService;
  const AddServicesScreen({super.key, this.existingService});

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
  final TextEditingController _timeRangeController = TextEditingController();

  // Focus nodes
  final FocusNode _titleFocus = FocusNode();
  final FocusNode _priceFocus = FocusNode();
  final FocusNode _locationFocus = FocusNode();
  final FocusNode _descriptionFocus = FocusNode();
  final FocusNode _accountFocus = FocusNode();
  final FocusNode _categoryFocus = FocusNode();
  final FocusNode _priceTypeFocus = FocusNode();
  final FocusNode _dateFocus = FocusNode();
  final FocusNode _timeRangeFocus = FocusNode();
  final FocusNode _featureFocus = FocusNode();
  final FocusNode _imageFocus = FocusNode();

  // Selected values
  String? _selectedCategory;
  String? _selectedPriceType;
  String? _selectedFeature;
  Uint8List? _pickedImageBytes;

  bool _isLoading = false;
  ServiceModel? _editingService;
  bool _isEditMode = false;

  // Colors
  final Color tealColor = const Color(0xFF00675B);
  final Color focusColor = const Color(0xFF00675B);
  final Color defaultBorderColor = Colors.grey.shade300;

  final List<String> priceTypes = ['Per Day', 'Per Event', 'Per Service', 'Per Ticket'];
  final List<Map<String, dynamic>> featureOptions = AppCategories.boostOptions;
  final CategoryService _categoryService = CategoryService();

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _priceController.addListener(_updateSummary);
    // Refresh UI on focus changes for animations
    _titleFocus.addListener(_refresh);
    _priceFocus.addListener(_refresh);
    _locationFocus.addListener(_refresh);
    _descriptionFocus.addListener(_refresh);
    _accountFocus.addListener(_refresh);
    _categoryFocus.addListener(_refresh);
    _priceTypeFocus.addListener(_refresh);
    _dateFocus.addListener(_refresh);
    _timeRangeFocus.addListener(_refresh);
    _featureFocus.addListener(_refresh);
    _imageFocus.addListener(_refresh);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Handle Arguments for Edit Mode
    if (!_isEditMode) {
      final args = ModalRoute.of(context)!.settings.arguments;
      if (args is ServiceModel) {
        _isEditMode = true;
        _editingService = args;
        _populateFields();
      }
    }
  }

  void _populateFields() {
    if (_editingService == null) return;

    _titleController.text = _editingService!.title;
    _descriptionController.text = _editingService!.description;
    _locationController.text = _editingService!.location;
    _accountController.text = _editingService!.accountNumber ?? '';
    _dateController.text = _editingService!.availableDays ?? '';
    _timeRangeController.text = _editingService!.timeRange ?? '';
    if (_editingService!.requestedBoostDays > 0) {
      _selectedFeature = _editingService!.requestedBoostDays.toString();
    }
    _selectedCategory = _editingService!.categoryId.trim().isNotEmpty
        ? _editingService!.categoryId.trim()
        : null;

    // Parse Price and PriceType cleanly without duplicating PKR prefix
    try {
      if (_editingService!.price.contains('/')) {
        final parts = _editingService!.price.split('/');
        _priceController.text = AppValidators.formatRawPriceAmount(parts[0]);
        final type = parts[1].trim();
        _selectedPriceType = priceTypes.contains(type) ? type : priceTypes.first;
      } else {
        _priceController.text = AppValidators.formatRawPriceAmount(_editingService!.price);
        _selectedPriceType = priceTypes.first;
      }
    } catch (e) {
      debugPrint("Error parsing price: $e");
    }

    // Safe Base64 decode
    if (_editingService!.imageBase64 != null && _editingService!.imageBase64!.isNotEmpty) {
      _pickedImageBytes = ImageUtils.tryDecodeBase64(_editingService!.imageBase64);
    }
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _priceController.removeListener(_updateSummary);
    _titleFocus.removeListener(_refresh);
    _priceFocus.removeListener(_refresh);
    _locationFocus.removeListener(_refresh);
    _descriptionFocus.removeListener(_refresh);
    _accountFocus.removeListener(_refresh);
    _categoryFocus.removeListener(_refresh);
    _priceTypeFocus.removeListener(_refresh);
    _dateFocus.removeListener(_refresh);
    _timeRangeFocus.removeListener(_refresh);
    _featureFocus.removeListener(_refresh);
    _imageFocus.removeListener(_refresh);

    _titleController.dispose();
    _priceController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    _accountController.dispose();
    _dateController.dispose();
    _timeRangeController.dispose();

    _titleFocus.dispose();
    _priceFocus.dispose();
    _locationFocus.dispose();
    _descriptionFocus.dispose();
    _accountFocus.dispose();
    _categoryFocus.dispose();
    _priceTypeFocus.dispose();
    _dateFocus.dispose();
    _timeRangeFocus.dispose();
    _featureFocus.dispose();
    _imageFocus.dispose();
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

  double get _totalSummaryPrice => _boostPrice;

  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(
      source: ImageSource.gallery, 
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 70, // Safe bounding under 250 KB for instant loads & Firestore storage
    );

    if (pickedFile == null) return;

    try {
      if (kIsWeb) {
        final bytes = await pickedFile.readAsBytes();
        setState(() {
          _pickedImageBytes = bytes;
        });
        debugPrint("📸 [WEB] Image picked - Size: ${bytes.lengthInBytes / 1024} KB");
      } else {
        final bytes = await pickedFile.readAsBytes();
        setState(() {
          _pickedImageBytes = bytes;
        });
        debugPrint("📸 [MOBILE] Image picked - Size: ${bytes.lengthInBytes / 1024} KB - Path: ${pickedFile.path}");
      }
    } catch (e) {
      debugPrint("❌ Error picking image: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking image: $e')),
        );
      }
    }
  }

  Future<void> _selectWorkingHours(BuildContext context) async {
    final start = await showTimePicker(
      context: context,
      helpText: AppStrings.tr('Select Start Time'),
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (start == null || !context.mounted) return;

    final end = await showTimePicker(
      context: context,
      helpText: AppStrings.tr('Select End Time'),
      initialTime: TimeOfDay(hour: (start.hour + 9) % 24, minute: start.minute),
    );
    if (end == null || !context.mounted) return;

    final formatted =
        '${AppValidators.formatWorkingHoursTime(start.hour, start.minute)} - '
        '${AppValidators.formatWorkingHoursTime(end.hour, end.minute)}';
    if (!AppValidators.isValidWorkingHoursRange(formatted)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppStrings.tr('End time must be after start time.')),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    setState(() => _timeRangeController.text = formatted);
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
    // If NOT edit mode, image is mandatory. If edit mode, image is optional (keep existing).
    bool hasImage = _pickedImageBytes != null || (_isEditMode && (_editingService?.imageBase64?.isNotEmpty ?? false));

    if (!_formKey.currentState!.validate() || _selectedCategory == null || _selectedPriceType == null || !hasImage) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please complete all fields and ensure an image is selected.')));
      return;
    }

    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("User not logged in");

      debugPrint("🚀 Starting service upload...");
      debugPrint("👤 User UID: ${user.uid}");
      if (_pickedImageBytes != null) {
        debugPrint("🖼️ Image bytes: ${_pickedImageBytes!.lengthInBytes} bytes (${_pickedImageBytes!.lengthInBytes / 1024} KB)");
      }
      debugPrint("📱 Platform: ${kIsWeb ? 'WEB' : defaultTargetPlatform.toString()}");

      final cleanPrice = AppValidators.formatRawPriceAmount(_priceController.text);
      final availableDays = _dateController.text.trim().isNotEmpty ? _dateController.text.trim() : null;
      final timeRange = _timeRangeController.text.trim().isNotEmpty ? _timeRangeController.text.trim() : null;
      final requestedBoost = int.tryParse(_selectedFeature ?? '') ?? 0;

      final service = ServiceModel(
        id: _isEditMode ? _editingService!.id : '', // Use existing ID if editing
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        price: "$cleanPrice / $_selectedPriceType",
        location: _locationController.text.trim(),
        categoryId: _selectedCategory!,
        providerId: user.uid,
        approvedStatus: _isEditMode ? _editingService!.approvedStatus : 'Pending',
        isActive: _isEditMode ? _editingService!.isActive : false,
        createdDate: _isEditMode ? _editingService!.createdDate : DateTime.now(),
        imageUrl: _isEditMode ? _editingService!.imageUrl : null,
        imageBase64: _isEditMode ? _editingService!.imageBase64 : null,
        rating: _isEditMode ? _editingService!.rating : 0.0,
        accountNumber: _accountController.text.trim(),
        availableDays: availableDays,
        timeRange: timeRange,
        requestedBoostDays: requestedBoost,
      );

      String createdId = _isEditMode ? _editingService!.id : '';
      if (_isEditMode) {
        debugPrint("🔄 Calling FirestoreService.updateService...");
        await FirestoreService().updateService(service, _pickedImageBytes);
      } else {
        debugPrint("📦 Calling FirestoreService.addService...");
        createdId = await FirestoreService().addService(service, _pickedImageBytes!);
      }
      debugPrint("✅ Service upload completed successfully!");

      if (mounted) {
        final canBoostNow = _isEditMode &&
            service.isActive &&
            ((service.approvedStatus ?? '').toLowerCase() == 'approved' ||
                (service.approvedStatus ?? '').toLowerCase() == 'active');

        if (requestedBoost > 0 && canBoostNow) {
          final serviceForAd = ServiceModel(
            id: createdId.isNotEmpty ? createdId : service.id,
            title: service.title,
            description: service.description,
            price: service.price,
            location: service.location,
            categoryId: service.categoryId,
            providerId: service.providerId,
            approvedStatus: service.approvedStatus,
            isActive: service.isActive,
            createdDate: service.createdDate,
            imageUrl: service.imageUrl,
            imageBase64: service.imageBase64 ?? (_pickedImageBytes != null ? base64Encode(_pickedImageBytes!) : null),
            rating: service.rating,
            accountNumber: service.accountNumber,
            availableDays: service.availableDays,
            timeRange: service.timeRange,
            requestedBoostDays: requestedBoost,
          );

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Service Updated! Redirecting to Ad Boost activation...')),
          );
          Navigator.pushReplacementNamed(
            context,
            '/activation_ads',
            arguments: {
              'service': serviceForAd,
              'boostDays': requestedBoost,
            },
          );
          return;
        }

        final successMsg = requestedBoost > 0
            ? 'Service submitted for Admin approval! Once approved, you can pay & activate your $requestedBoost-Day Boost.'
            : (_isEditMode ? 'Service Updated Successfully!' : 'Service submitted for Admin approval!');
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(successMsg)));
        Navigator.pop(context, true); // Return true to trigger refresh
      }
    } catch (e) {
      debugPrint("❌ Failed to upload service: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldColor(context),
      appBar: AppTheme.buildAppBar(context, title: context.tx(_isEditMode ? "Edit Service" : "Add Service")),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLabel("Select Services Category (Admin-Managed)"),
              StreamBuilder<List<String>>(
                stream: _categoryService.streamActiveCategories(),
                builder: (context, catSnap) {
                  final liveCats = catSnap.data ?? AppCategories.serviceCategories;
                  final dropdownItems = liveCats.isNotEmpty
                      ? liveCats
                      : AppCategories.serviceCategories;
                  final effectiveValue = (_selectedCategory != null && dropdownItems.contains(_selectedCategory))
                      ? _selectedCategory
                      : null;
                  return _buildHoverInput(
                    focusNode: _categoryFocus,
                    child: _buildDropdownField<String>(
                      value: effectiveValue,
                      hint: dropdownItems.isEmpty ? "No active categories from Admin" : "Select Category",
                      items: dropdownItems,
                      focusNode: _categoryFocus,
                      onChanged: (v) => setState(() => _selectedCategory = v),
                      validator: (v) => v == null ? 'Required' : null,
                    ),
                  );
                },
              ),
              const SizedBox(height: 15),

              _buildLabel(context.tx("Service Title")),
              _buildHoverInput(
                focusNode: _titleFocus,
                child: _buildTextField(controller: _titleController, hintText: context.tx("Enter Service Title"), focusNode: _titleFocus),
              ),
              const SizedBox(height: 15),

              _buildLabel(context.tx("Price & Type")),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: _buildHoverInput(
                      focusNode: _priceFocus,
                      child: _buildTextField(
                        controller: _priceController,
                        hintText: "Amount",
                        focusNode: _priceFocus,
                        keyboardType: TextInputType.number,
                        validator: (v) => AppValidators.parsePositivePrice(v ?? '') == null
                            ? 'Enter valid amount > 0'
                            : null,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(flex: 3, child: _buildHoverInput(focusNode: _priceTypeFocus, child: _buildDropdownField<String>(value: _selectedPriceType, hint: "Per Event", items: priceTypes, focusNode: _priceTypeFocus, onChanged: (v) => setState(() => _selectedPriceType = v)))),
                ],
              ),
              const SizedBox(height: 15),

              _buildLabel(context.tx("Account Number / IBAN")),
              _buildHoverInput(
                focusNode: _accountFocus,
                child: _buildTextField(
                  controller: _accountController,
                  hintText: "10-24 digit Account / IBAN",
                  focusNode: _accountFocus,
                  keyboardType: TextInputType.text,
                  validator: (v) => AppValidators.isValidAccountNumber(v ?? '')
                      ? null
                      : 'Enter a valid 10-24 character account or IBAN',
                ),
              ),
              const SizedBox(height: 15),

              _buildLabel(context.tx("Location")),
              _buildHoverInput(focusNode: _locationFocus, child: _buildTextField(controller: _locationController, hintText: context.tx("Enter Location"), focusNode: _locationFocus)),
              const SizedBox(height: 15),

              _buildLabel(context.tx("Description")),
              _buildHoverInput(focusNode: _descriptionFocus, child: _buildTextField(controller: _descriptionController, hintText: context.tx("Enter Description"), maxLines: 3, focusNode: _descriptionFocus)),
              const SizedBox(height: 20),

              _buildAddPictureSection(),
              const SizedBox(height: 20),

              _buildLabel(context.tx("Available From Date")),
              _buildHoverInput(focusNode: _dateFocus, child: _buildDateField()), // Date picker hover
              const SizedBox(height: 15),

              _buildLabel(AppStrings.tr("Working Hours (Optional)")),
              _buildHoverInput(
                focusNode: _timeRangeFocus,
                child: _buildTextField(
                  controller: _timeRangeController,
                  hintText: "e.g. 09:00 AM - 06:00 PM",
                  focusNode: _timeRangeFocus,
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_timeRangeController.text.isNotEmpty)
                        IconButton(
                          tooltip: AppStrings.tr('Clear'),
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () => setState(() => _timeRangeController.clear()),
                        ),
                      IconButton(
                        tooltip: AppStrings.tr('Pick Working Hours'),
                        icon: const Icon(Icons.access_time_rounded),
                        onPressed: () => _selectWorkingHours(context),
                      ),
                    ],
                  ),
                  validator: (v) => AppValidators.isValidWorkingHoursRange(v)
                      ? null
                      : AppStrings.tr('Use format 09:00 AM - 06:00 PM'),
                ),
              ),
              const SizedBox(height: 20),

              _buildLabel("Request Ad Boost Plan (Paid After Admin Approval)"),
              _buildHoverInput(
                focusNode: _featureFocus,
                child: Column(
                  children: featureOptions.map((opt) => CheckboxListTile(
                    title: Text("${opt['label']} (PKR ${opt['price']})"),
                    value: _selectedFeature == opt['value'],
                    onChanged: (val) {
                      _featureFocus.requestFocus();
                      setState(() => _selectedFeature = val! ? opt['value'] : null);
                    },
                    activeColor: tealColor,
                  )).toList(),
                ),
              ),
              const SizedBox(height: 20),

              _buildSummaryBox(),
              const SizedBox(height: 30),

              _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : AnimatedButton(
                      onPressed: _submitToFirebase,
                      text: context.tx(_isEditMode ? "Update Service" : "Upload Service"),
                      color: tealColor,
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

  Widget _buildLabel(String text) => Padding(padding: const EdgeInsets.only(bottom: 8.0, left: 4), child: Text(text, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textColor(context))));

  Widget _buildTextField({required TextEditingController controller, required String hintText, required FocusNode focusNode, int maxLines = 1, TextInputType keyboardType = TextInputType.text, String? Function(String?)? validator, Widget? suffixIcon}) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      focusNode: focusNode,
      decoration: InputDecoration(hintText: hintText, border: InputBorder.none, contentPadding: const EdgeInsets.all(16), suffixIcon: suffixIcon),
      validator: validator ?? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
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
    focusNode: _dateFocus,
    onTap: () {
      try {
        _dateFocus.requestFocus();
        _selectDate(context);
      } catch (e) {
        debugPrint("DatePicker Error: $e");
      }
    },
    decoration: const InputDecoration(hintText: "dd/mm/yyyy", border: InputBorder.none, contentPadding: EdgeInsets.all(16), suffixIcon: Icon(Icons.calendar_today, size: 20)),
  );

  Widget _buildAddPictureSection() {
    bool hasImg = _pickedImageBytes != null;
    return GestureDetector(
      onTap: () {
        try {
          _imageFocus.requestFocus();
          _pickImage();
        } catch (e) {
          debugPrint("ImagePicker Error: $e");
        }
      },
      child: _HoverContainer(
        focusNode: _imageFocus,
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
          _summaryRow("Service Price", "PKR ${_baseServicePrice.toInt()}"),
          _summaryRow("Platform Listing Fee", "Free"),
          _summaryRow("Boost Charge (Optional)", "PKR ${_boostPrice.toInt()}", isRed: _boostPrice > 0),
          const Divider(),
          _summaryRow("Boost Due Now", "PKR ${_totalSummaryPrice.toInt()}", isBold: true),
        ],
      ),
    );
  }

  Widget _summaryRow(String l, String v, {bool isRed = false, bool isBold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(l), Text(v, style: TextStyle(color: isRed ? Colors.red : (isBold ? tealColor : AppTheme.textColor(context)), fontWeight: isBold ? FontWeight.bold : FontWeight.normal))]),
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
    bool isDesktop = kIsWeb || defaultTargetPlatform == TargetPlatform.windows || defaultTargetPlatform == TargetPlatform.macOS || defaultTargetPlatform == TargetPlatform.linux;
    bool isActive = (isDesktop && _isHovered) || widget.focusNode.hasFocus;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          color: AppTheme.surfaceColor(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isActive ? AppTheme.accentColor(context) : AppTheme.borderColor(context), width: isActive ? 1.5 : 1.0),
          boxShadow: [
            BoxShadow(
              color: isActive ? Colors.black.withOpacity(0.08) : Colors.black.withOpacity(0.03),
              blurRadius: isActive ? 12 : 4,
              offset: Offset(0, isActive ? 4 : 2),
            )
          ],
        ),
        // Hover animation (translate) only on Desktop to avoid InputConnection issues on mobile
        transform: (isDesktop && isActive) ? (Matrix4.identity()..translate(0, -2, 0)) : Matrix4.identity(),
        child: widget.child,
      ),
    );
  }
}