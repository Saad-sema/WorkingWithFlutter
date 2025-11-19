import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as path;
import 'package:carousel_slider/carousel_slider.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  runApp(ManiarOpticiansApp());
}

class ManiarOpticiansApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Maniar Opticians',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.teal,
        textTheme: GoogleFonts.poppinsTextTheme(),
      ),
      home: CategoryListPage(),
    );
  }
}

class Category {
  final int? id;
  final String name;
  final String image;
  final String? description;
  Category({this.id, required this.name, required this.image, this.description});
}

class Brand {
  final int? id;
  final int categoryId;
  final String name;
  final String image;
  final String? description;
  Brand({this.id, required this.categoryId, required this.name, required this.image, this.description});
}

class Product {
  final int? id;
  final int brandId;
  final String name;
  final String description;
  final List<String> images;
  Product({this.id, required this.brandId, required this.name, required this.description, required this.images});
}

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  DatabaseHelper._init();

  Future<Database> get database async {
    _database ??= await _initDB('maniar_opticians.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dir = await getDatabasesPath();
    final dbPath = path.join(dir, filePath);
    return await openDatabase(dbPath, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('CREATE TABLE categories (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, image TEXT, description TEXT)');
    await db.execute('CREATE TABLE brands (id INTEGER PRIMARY KEY AUTOINCREMENT, categoryId INTEGER, name TEXT, image TEXT, description TEXT)');
    await db.execute('CREATE TABLE products (id INTEGER PRIMARY KEY AUTOINCREMENT, brandId INTEGER, name TEXT, description TEXT)');
    await db.execute('CREATE TABLE product_images (id INTEGER PRIMARY KEY AUTOINCREMENT, productId INTEGER, imagePath TEXT)');
  }

  Future<void> insertCategory(Category c) async {
    final db = await instance.database;
    await db.insert('categories', {'name': c.name, 'image': c.image, 'description': c.description ?? ''});
  }

  Future<List<Category>> fetchCategories() async {
    final db = await instance.database;
    final result = await db.query('categories');
    return result.map((e) => Category(
      id: e['id'] as int,
      name: e['name'].toString(),
      image: e['image'].toString(),
      description: (e['description'] ?? '').toString(),
    )).toList();
  }

  Future<void> insertBrand(Brand b) async {
    final db = await instance.database;
    await db.insert('brands', {
      'categoryId': b.categoryId,
      'name': b.name,
      'image': b.image,
      'description': b.description ?? ''
    });
  }

  Future<List<Brand>> fetchBrands(int categoryId) async {
    final db = await instance.database;
    final result = await db.query('brands', where: 'categoryId = ?', whereArgs: [categoryId]);
    return result.map((e) => Brand(
      id: e['id'] as int,
      categoryId: e['categoryId'] as int,
      name: e['name'].toString(),
      image: e['image'].toString(),
      description: (e['description'] ?? '').toString(),
    )).toList();
  }

  Future<void> insertProduct(Product p) async {
    final db = await instance.database;
    final pid = await db.insert('products',
        {'brandId': p.brandId, 'name': p.name, 'description': p.description});
    for (String img in p.images) {
      await db.insert('product_images', {'productId': pid, 'imagePath': img});
    }
  }

  Future<List<Product>> fetchProducts(int brandId) async {
    final db = await instance.database;
    final productsData = await db.query('products', where: 'brandId = ?', whereArgs: [brandId]);
    List<Product> list = [];
    for (var p in productsData) {
      final images = await db.query('product_images', where: 'productId=?', whereArgs: [p['id']]);
      list.add(Product(
        id: p['id'] as int,
        brandId: brandId,
        name: p['name'].toString(),
        description: (p['description'] ?? '').toString(),
        images: images.map((i) => i['imagePath'].toString()).toList(),
      ));
    }
    return list;
  }

  Future<void> deleteRecord(String table, int id) async {
    final db = await instance.database;
    await db.delete(table, where: 'id=?', whereArgs: [id]);
  }
}

class CategoryListPage extends StatefulWidget {
  @override
  State<CategoryListPage> createState() => _CategoryListPageState();
}

class _CategoryListPageState extends State<CategoryListPage> {
  List<Category> categories = [];
  int? selectedId;

  void _load() async {
    categories = await DatabaseHelper.instance.fetchCategories();
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<bool?> _showDeleteDialog(String name) => showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text("Delete Category?"),
      content: Text("Do you want to delete “$name”?"),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text("Cancel")),
        TextButton(onPressed: () => Navigator.pop(context, true), child: Text("Delete", style: TextStyle(color: Colors.red))),
      ],
    ),
  );

  void _confirmDelete(int id, String name) async {
    final confirmed = await _showDeleteDialog(name);
    if (confirmed == true) {
      await DatabaseHelper.instance.deleteRecord('categories', id);
      _load();
    }
  }

  void _addCategoryDialog() async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    XFile? img;
    final picker = ImagePicker();

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (contextSB, setSB) => AlertDialog(
          backgroundColor: Colors.white,
          title: Text("Add Category"),
          content: SingleChildScrollView(
            child: Column(
              children: [
                TextField(controller: nameCtrl, decoration: InputDecoration(labelText: "Category Name")),
                TextField(controller: descCtrl, decoration: InputDecoration(labelText: "Description (optional)")),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () async {
                    final pick = await picker.pickImage(source: ImageSource.gallery);
                    if (pick != null) setSB(() => img = pick);
                  },
                  child: img == null
                      ? Container(height: 120, color: Colors.grey[200], child: Icon(Icons.add_a_photo, color: Colors.grey[600]))
                      : Image.file(File(img!.path), height: 120, fit: BoxFit.cover),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () async {
                  if (nameCtrl.text.isNotEmpty && img != null) {
                    final dir = await getApplicationDocumentsDirectory();
                    final imagePath = path.join(dir.path, DateTime.now().millisecondsSinceEpoch.toString() + ".png");
                    await File(img!.path).copy(imagePath);
                    await DatabaseHelper.instance.insertCategory(Category(name: nameCtrl.text, image: imagePath, description: descCtrl.text));
                    Navigator.pop(ctx);
                    _load();
                  }
                },
                child: Text("Save"))
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Maniar Opticians")),
      floatingActionButton: FloatingActionButton(
        onPressed: _addCategoryDialog,
        child: Icon(Icons.add),
      ),
      body: GridView.builder(
        padding: EdgeInsets.all(10),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 0.85),
        itemCount: categories.length,
        itemBuilder: (context, i) {
          final cat = categories[i];
          final bool isSelected = selectedId == cat.id;
          return GestureDetector(
            onLongPress: () {
              setState(() => selectedId = cat.id);
              _confirmDelete(cat.id!, cat.name);
              Future.delayed(Duration(seconds: 1), () => setState(() => selectedId = null));
            },
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BrandListPage(category: cat))),
            child: AnimatedContainer(
              duration: Duration(milliseconds: 300),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: isSelected ? Colors.redAccent : Colors.transparent, width: 3),
                boxShadow: [
                  BoxShadow(color: Colors.grey.withOpacity(0.3), blurRadius: 8, offset: Offset(0, 4)),
                ],
                color: Colors.white,
              ),
              margin: EdgeInsets.symmetric(vertical: 5),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(File(cat.image), fit: BoxFit.cover),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.black54, Colors.transparent],
                          begin: Alignment.bottomCenter,
                          end: Alignment.center,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 8,
                      left: 8,
                      right: 8,
                      child: Text(
                        cat.name,
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// BrandListPage, ProductListPage, ProductViewPage सेम लॉजिक के साथ styled हैं
// मैंने संक्षेप में दिखाया है, पूरी file में apply करें जैसे नीचे:

class BrandListPage extends StatefulWidget {
  final Category category;
  BrandListPage({required this.category});
  @override
  State<BrandListPage> createState() => _BrandListPageState();
}

class _BrandListPageState extends State<BrandListPage> {
  List<Brand> brands = [];
  int? selectedId;

  void _load() async {
    brands = await DatabaseHelper.instance.fetchBrands(widget.category.id!);
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<bool?> _showDeleteDialog(String name) => showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text("Delete Brand?"),
      content: Text("Do you want to delete “$name”?"),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text("Cancel")),
        TextButton(onPressed: () => Navigator.pop(context, true), child: Text("Delete", style: TextStyle(color: Colors.red))),
      ],
    ),
  );

  void _confirmDelete(int id, String name) async {
    final confirmed = await _showDeleteDialog(name);
    if (confirmed == true) {
      await DatabaseHelper.instance.deleteRecord('brands', id);
      _load();
    }
  }

  void _addBrand() async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    XFile? image;
    final picker = ImagePicker();

    await showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (c, sB) => AlertDialog(
          title: Text('Add Brand'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: InputDecoration(labelText: 'Brand Name')),
              TextField(controller: descCtrl, decoration: InputDecoration(labelText: 'Description (optional)')),
              SizedBox(height: 8),
              GestureDetector(
                onTap: () async {
                  final picked = await picker.pickImage(source: ImageSource.gallery);
                  if (picked != null) sB(() => image = picked);
                },
                child: image == null
                    ? Container(height: 120, color: Colors.grey[200], child: Icon(Icons.add_a_photo))
                    : Image.file(File(image!.path), height: 120),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () async {
              if (nameCtrl.text.isNotEmpty && image != null) {
                final dir = await getApplicationDocumentsDirectory();
                final imgPath = path.join(dir.path, '${DateTime.now().millisecondsSinceEpoch}.png');
                await File(image!.path).copy(imgPath);
                await DatabaseHelper.instance.insertBrand(
                  Brand(
                    categoryId: widget.category.id!,
                    name: nameCtrl.text,
                    image: imgPath,
                    description: descCtrl.text,
                  ),
                );
                Navigator.pop(context);
                _load();
              }
            }, child: Text('Save')),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.category.name)),
      floatingActionButton: FloatingActionButton(
        onPressed: _addBrand,
        child: Icon(Icons.add),
      ),
      body: GridView.builder(
          padding: EdgeInsets.all(10),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing:12,
            childAspectRatio: 0.80,
          ),
          itemCount: brands.length,
          itemBuilder: (context, i) {
            final b = brands[i];
            final selected = selectedId == b.id;
            return GestureDetector(
              onLongPress: () {
                setState(() => selectedId = b.id);
                _confirmDelete(b.id!, b.name);
                Future.delayed(Duration(milliseconds: 1200), () {
                  if (mounted) setState(() => selectedId = null);
                });
              },
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductListPage(brand: b))),
              child: AnimatedContainer(
                duration: Duration(milliseconds: 300),
                margin: EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  border: Border.all(color: selected ? Colors.redAccent : Colors.transparent, width: 3),
                  borderRadius: BorderRadius.circular(16),
                  color: Colors.white,
                  boxShadow: [BoxShadow(color: Colors.grey.shade300, blurRadius: 7, offset: Offset(0, 4))],
                ),
                child: Column(
                  children: [
                    ClipRRect(
                        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
                        child: Image.file(File(b.image), height: 120, width: double.infinity, fit: BoxFit.cover)
                    ),
                    Padding(
                      padding: EdgeInsets.all(10),
                      child: Text(b.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ),
                    if ((b.description ?? '').isNotEmpty)
                      Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10.0),
                          child: Text(b.description ?? '', maxLines: 2, overflow: TextOverflow.ellipsis)
                      )
                  ],
                ),
              ),
            );
          }
      ),
    );
  }
}

class ProductListPage extends StatefulWidget {
  final Brand brand;
  ProductListPage({required this.brand});
  @override
  State<ProductListPage> createState() => _ProductListPageState();
}

class _ProductListPageState extends State<ProductListPage> {
  List<Product> products = [];
  int? selectedId;

  void _load() async {
    products = await DatabaseHelper.instance.fetchProducts(widget.brand.id!);
    setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _confirmDelete(int id, String name) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("Delete Product?"),
        content: Text("Do you want to delete “$name”?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text("Cancel")),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text("Delete", style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (confirmed == true) {
      await DatabaseHelper.instance.deleteRecord('products', id);
      _load();
    }
  }

  void _addProduct() async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    List<XFile> images = [];
    final picker = ImagePicker();

    await showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (c, sB) => AlertDialog(
          title: Text('Add Product'),
          content: SingleChildScrollView(
            child: Column(
              children: [
                TextField(controller: nameCtrl, decoration: InputDecoration(labelText: "Product Name")),
                TextField(controller: descCtrl, decoration: InputDecoration(labelText: "Description (optional)")),
                Wrap(children: images.map((x) => Padding(padding: EdgeInsets.all(5), child: Image.file(File(x.path), width: 60, height: 60))).toList()),
                TextButton.icon(
                  onPressed: () async {
                    final picked = await picker.pickMultiImage();
                    if (picked.isNotEmpty) sB(() => images = picked);
                  },
                  icon: Icon(Icons.add_a_photo),
                  label: Text("Add Images"),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () async {
              if (nameCtrl.text.isNotEmpty && images.isNotEmpty) {
                final dir = await getApplicationDocumentsDirectory();
                List<String> paths = [];
                for (var img in images) {
                  final newPath = path.join(dir.path, '${DateTime.now().millisecondsSinceEpoch}_${img.name}');
                  await File(img.path).copy(newPath);
                  paths.add(newPath);
                }
                await DatabaseHelper.instance.insertProduct(Product(
                    brandId: widget.brand.id!,
                    name: nameCtrl.text,
                    description: descCtrl.text,
                    images: paths
                ));
                Navigator.pop(context);
                _load();
              }
            }, child: Text("Save"))
          ],
        ),
      ),
    );
  }

  void _viewProduct(Product p) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => ProductViewPage(product: p)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("${widget.brand.name} Products")),
      floatingActionButton: FloatingActionButton(onPressed: _addProduct, child: Icon(Icons.add)),
      body: products.isEmpty
          ? Center(child: Text("No Products Added"))
          : ListView.builder(
        itemCount: products.length,
        itemBuilder: (context, i) {
          final p = products[i];
          final selected = selectedId == p.id;
          return GestureDetector(
            onLongPress: () {
              setState(() => selectedId = p.id);
              _confirmDelete(p.id!, p.name);
              Future.delayed(Duration(milliseconds: 1500), () {
                if (mounted) setState(() => selectedId = null);
              });
            },
            onTap: () => _viewProduct(p),
            child: AnimatedContainer(
              margin: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              duration: Duration(milliseconds: 350),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: selected ? Colors.redAccent : Colors.transparent, width: 3),
                boxShadow: [BoxShadow(color: Colors.grey.shade300, blurRadius: 7, offset: Offset(0, 3))],
              ),
              child: ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.file(File(p.images.first), width: 60, height: 60, fit: BoxFit.cover),
                ),
                title: Text(p.name, style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(p.description.isNotEmpty ? p.description : "Tap to view details"),
              ),
            ),
          );
        },
      ),
    );
  }
}

class ProductViewPage extends StatelessWidget {
  final Product product;
  ProductViewPage({required this.product});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(product.name)),
      body: SingleChildScrollView(
        child: Column(
          children: [
            CarouselSlider(
              options: CarouselOptions(height: 270, enlargeCenterPage: true, enableInfiniteScroll: true, autoPlay: true),
              items: product.images.map((img) {
                return Container(
                  margin: EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 6)],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.file(
                      File(img),
                      fit: BoxFit.cover,
                      width: double.infinity,
                    ),
                  ),
                );
              }).toList(),
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Text(
                product.description.isEmpty ? "No Description Available" : product.description,
                style: TextStyle(fontSize: 16, height: 1.4),
              ),
            )
          ],
        ),
      ),
    );
  }
}
