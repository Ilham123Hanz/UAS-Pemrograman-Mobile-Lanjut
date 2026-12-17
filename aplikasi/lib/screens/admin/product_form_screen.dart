// lib/screens/admin/product_form_screen.dart
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/app_colors.dart';
import '../../models/cart.dart';
import '../../services/product_service.dart';
import '../../widgets/product_image.dart';

class ProductFormScreen extends StatefulWidget {
  /// Kalau null: mode tambah produk (POST).
  /// Kalau diisi: mode edit produk (PUT), field terisi dari produk ini.
  final Product? product;

  const ProductFormScreen({super.key, this.product});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  static const _maxImageBytes = 2048 * 1024; // sesuai dokumentasi API: maks. 2048 KB
  static const _allowedExt = ['jpg', 'jpeg', 'png', 'webp'];

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _slug;
  late final TextEditingController _sku;
  late final TextEditingController _description;
  late final TextEditingController _price;
  late final TextEditingController _stock;
  late final TextEditingController _weight;

  List<Category> _categories = [];
  int? _categoryId;
  bool _isActive = true;
  Uint8List? _imageBytes;
  String? _imageName;
  bool _loadingCategories = true;
  bool _saving = false;

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _name = TextEditingController(text: p?.name ?? '');
    _slug = TextEditingController(text: p?.slug ?? '');
    _sku = TextEditingController(text: p?.sku ?? '');
    _description = TextEditingController(text: p?.description ?? '');
    _price = TextEditingController(text: p == null ? '' : _numText(p.price));
    _stock = TextEditingController(text: p == null ? '' : '${p.stock}');
    _weight = TextEditingController(
      text: p == null || p.weight == 0 ? '' : _numText(p.weight),
    );
    _categoryId = p?.category?.id;
    _isActive = p?.isActive ?? true;
    _loadCategories();
  }

  @override
  void dispose() {
    for (final c in [_name, _slug, _sku, _description, _price, _stock, _weight]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _numText(double v) {
    return v == v.roundToDouble() ? v.toInt().toString() : v.toString();
  }

  static double? _parseNum(String text) {
    return double.tryParse(text.trim().replaceAll(',', '.'));
  }

  Future<void> _loadCategories() async {
    try {
      final cats = await ProductService.instance.fetchCategories();
      if (mounted) setState(() => _categories = cats);
    } catch (e) {
      _snack(errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _loadingCategories = false);
    }
  }

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (picked == null) return;

    final ext = picked.name.split('.').last.toLowerCase();
    if (!_allowedExt.contains(ext)) {
      _snack('Format gambar harus JPG, PNG, atau WEBP.', error: true);
      return;
    }

    final bytes = await picked.readAsBytes();
    if (bytes.length > _maxImageBytes) {
      _snack('Ukuran gambar maksimal 2 MB.', error: true);
      return;
    }
    if (!mounted) return;
    setState(() {
      _imageBytes = bytes;
      _imageName = picked.name;
    });
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final input = ProductInput(
      categoryId: _categoryId,
      name: _name.text.trim(),
      slug: _slug.text.trim(),
      sku: _sku.text.trim(),
      description: _description.text.trim(),
      price: _parseNum(_price.text)!,
      stock: int.parse(_stock.text.trim()),
      weight: _parseNum(_weight.text),
      isActive: _isActive,
      imageBytes: _imageBytes,
      imageName: _imageName,
    );

    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await ProductService.instance.updateProduct(widget.product!.id, input);
      } else {
        await ProductService.instance.createProduct(input);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      _snack(errorMessage(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? Colors.red : null,
      ),
    );
  }

  // Validator
  String? _required(String? v) {
    return (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null;
  }

  String? _priceValidator(String? v) {
    final n = _parseNum(v ?? '');
    if (n == null) return 'Isi angka yang valid';
    if (n < 0) return 'Harga minimal 0';
    return null;
  }

  String? _stockValidator(String? v) {
    final n = int.tryParse((v ?? '').trim());
    if (n == null) return 'Isi bilangan bulat';
    if (n < 0) return 'Stok minimal 0';
    return null;
  }

  String? _optionalNumber(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final n = _parseNum(v);
    if (n == null || n < 0) return 'Isi angka 0 atau lebih';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Produk' : 'Tambah Produk'),
        backgroundColor: Colors.white,
        foregroundColor: textPrimary,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _imageSection(),
            const SizedBox(height: 16),
            _field(_name, 'Nama Produk *',
                maxLength: 255, validator: _required),
            _field(_sku, 'SKU *', maxLength: 100, validator: _required),
            _field(_slug, 'Slug (kosongkan untuk otomatis)'),
            _field(_description, 'Deskripsi', maxLines: 3),
            Row(
              children: [
                Expanded(
                  child: _field(
                    _price,
                    'Harga (Rp) *',
                    keyboard: const TextInputType.numberWithOptions(decimal: true),
                    validator: _priceValidator,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _field(
                    _stock,
                    'Stok *',
                    keyboard: TextInputType.number,
                    validator: _stockValidator,
                  ),
                ),
              ],
            ),
            _field(
              _weight,
              'Berat (kg)',
              keyboard: const TextInputType.numberWithOptions(decimal: true),
              validator: _optionalNumber,
            ),
            _categoryDropdown(),
            SwitchListTile(
              value: _isActive,
              onChanged: (v) => setState(() => _isActive = v),
              title: const Text('Produk aktif'),
              subtitle: const Text(
                'Produk nonaktif tidak tampil di daftar produk.',
              ),
              tileColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        color: Colors.white,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: brandBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        _isEdit ? 'Simpan Perubahan' : 'Tambah Produk',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _imageSection() {
    final Widget preview = _imageBytes != null
        ? Image.memory(_imageBytes!, fit: BoxFit.cover)
        : ProductImage(
            url: widget.product?.image,
            name: _name.text,
            iconSize: 40,
          );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 180,
              width: double.infinity,
              child: preview,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _pickImage,
            icon: const Icon(Icons.image_outlined),
            label: Text(_imageBytes != null ? 'Ganti Gambar' : 'Pilih Gambar'),
          ),
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              'JPG, PNG, atau WEBP. Maks. 2 MB.',
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    int maxLines = 1,
    int? maxLength,
    TextInputType? keyboard,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        maxLength: maxLength,
        keyboardType: keyboard,
        validator: validator,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Widget _categoryDropdown() {
    // Kalau kategori produk tidak ada di daftar, jangan kirim value-nya
    // (DropdownButton akan error jika value tidak ada di items)
    final validValue =
        _categories.any((c) => c.id == _categoryId) ? _categoryId : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<int?>(
        value: validValue,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: _loadingCategories ? 'Memuat kategori...' : 'Kategori',
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        items: [
          const DropdownMenuItem<int?>(
            value: null,
            child: Text('Tanpa kategori'),
          ),
          ..._categories.map(
            (c) => DropdownMenuItem<int?>(value: c.id, child: Text(c.name)),
          ),
        ],
        onChanged: _loadingCategories
            ? null
            : (v) => setState(() => _categoryId = v),
      ),
    );
  }
}
